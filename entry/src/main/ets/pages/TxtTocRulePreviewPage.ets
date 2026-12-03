/**
 * 目录规则预览页，对齐上游 `ui/book/toc/rule/preview/TxtTocRulePreviewScreen.kt`。
 *
 * 上游从目录页菜单进「选择目录规则」，每张卡片右下角显示这条规则能把当前书切成多少章，
 * 点开卡片能看到前 500 章标题，选好直接应用（写回 book.tocUrl 并重切目录）。
 * 本地此前只有规则管理页（增删改查 + 单条正则测试），看不到「这条规则对这本书切出什么」，
 * 用户只能保存后回目录页试，试错成本高。
 *
 * 与上游的三处形态差异（写进 docs/parity/TXT-READER.md 的差异说明）：
 * 1. 上游卡片计数是异步逐条算、未算出时显示进度圈；本地保留同样的 `-1 = 未算出` 占位与进度圈，
 *    但整批扫描一次性交给 taskpool worker（见 `TocRulePreviewEngine`），主线程只等结果。
 * 2. 上游编辑规则走独立 `RuleEditSheet`；本地复用规则管理页的编辑面板，这里只提供跳转。
 * 3. 上游应用规则走 `BookPageResult` 回传到目录页；本地直接在当前页回写并重切。
 */
import { AppGlyph } from '../components/AppGlyph';
import { Book } from '../model/Book';
import { TxtTocRule } from '../model/TxtTocRule';
import { BookRepository } from '../data/BookRepository';
import { TxtTocRuleRepository } from '../data/TxtTocRuleRepository';
import { TocRulePreviewEngine } from '../data/TocRulePreviewEngine';
import { SearchBar } from '../components/booksource/SearchBar';
import { BODY_LARGE, BODY_MEDIUM, BODY_SMALL, HEADLINE_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';

/** 一条规则的预览条目：`totalCount < 0` 表示还没算出来。 */
interface TocRulePreviewItem {
  rule: TxtTocRule;
  /** 上游 `chapterCount`：实际收进 chapters 的条数（≤ 500）。 */
  chapterCount: number;
  totalCount: number;
  chapterTitles: string[];
}

@Component
export struct TxtTocRulePreviewPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  /** 上游 `GlassCard` 默认容器色取 `surfaceContainer`（`GlassCard.kt:53`）。 */
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  /**
   * 项目背景图（日夜两套由 `Index.publishThemeCardStyle` 按当前主题选好）。
   *
   * 上游 `RulePreviewCard` / `RulePreviewListItem` 都用 `GlassCard`，而 `GlassCard` 的
   * `BaseCardContent(useItemBackground = true)` 会在内容下面铺一层 `appContainerBackground(Item)`
   * （`GlassCard.kt:36-44` + `:143-158`），也就是主题里配的「项目背景图片」。
   * 本地原来只有底色，缺这一层。
   */
  @StorageProp('themeItemBackground') themeItemBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  /** 状态栏高度（vp）：顶栏要让开它，与 `ReaderSearchPage.ets` 同一套做法。 */
  @StorageProp('appTopInset') appTopInset: number = 0;
  @Prop book: Book = {
    id: '', title: '', author: '', category: '', lastChapter: '', progress: 0, isLocal: true
  };
  onBack: () => void = () => {};
  /** 应用选中的规则：由 Index 负责落库并重切目录。 */
  onApplyRule: (chapterRule: string, ruleName: string) => Promise<void> = async (_rule: string, _name: string) => {};
  /** 跳到规则管理页；上游这里是顶栏第三个按钮（设置图标）。 */
  onOpenManagePage: () => void = () => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  @State items: TocRulePreviewItem[] = [];
  @State loading: boolean = true;
  /** 网格 / 列表；默认网格，与上游 `isGridLayout = true` 同。 */
  @State gridLayout: boolean = true;
  @State showSearch: boolean = false;
  @State searchQuery: string = '';
  /**
   * 当前书已固定的章节正则（上游 `TxtTocRulePreviewUiState.currentRule`，
   * `TxtTocRulePreviewViewModel.kt:103` 的 `currentTocRegex ?: book?.tocUrl ?: ""`），载入后不再改变。
   */
  @State currentRule: string = '';
  /**
   * 当前选中的章节正则（上游 `selectedRule`）：初始等于 `currentRule`，点卡片只改它，
   * 卡片选中描边和「应用」按钮都读它（`TxtTocRulePreviewScreen.kt:258/:279`）。
   */
  @State selectedRule: string = '';
  /** 正在应用规则，防重入。 */
  @State applying: boolean = false;
  /**
   * 扫描轮次序号。上游 `computeChaptersLazy` 先 `lazyComputeJob?.cancel()` 再起新协程，
   * 取消掉的旧协程即使算完也不写回（`ensureActive()` 会抛）。本地是 taskpool 批量扫，
   * 用这个序号做同样的事：await 回来后序号变了就丢弃结果。
   */
  private scanSeq: number = 0;

  /**
   * 当前打开的章节列表面板对应的规则 id；-1 表示未打开。
   * 上游 `activeSheet = TxtTocRulePreviewSheet.ChapterList(item)` 存的是整个 item，
   * 本地只留 id 再回查列表，避免规则改名后对不上（旧实现按名字匹配，重名会串）。
   */
  /** 章节面板是否可见。
   * 不能用 `sheetRuleId >= 0` 当开关：内置规则的 id 是 -1..-12 的负数
   * （`resources/rawfile/txttoc/builtin-rules.json`），用数字哨兵会把它们全判成「未选中」，
   * 点卡片打不开面板（真机实测）。上游是 `activeSheet: Sheet?` 可空对象，没有这个问题。
   */
  @State sheetVisible: boolean = false;
  @State sheetRuleId: number = -1;
  @State sheetChapterTitles: string[] = [];
  @State sheetTotalCount: number = 0;
  /** 正在编辑的规则；undefined 表示编辑面板未打开（上游 `editingRule`）。 */
  @State editingRule: TxtTocRule | undefined = undefined;
  @State editName: string = '';
  @State editChapterRule: string = '';
  @State editExample: string = '';
  @State editVolumeRule: string = '';
  /** 编辑面板的复制/粘贴菜单是否展开（上游 RuleEditSheet 的 MoreVert 下拉）。 */
  @State editMenuVisible: boolean = false;

  aboutToAppear(): void {
    // 上游 `currentTocRegex ?: book?.tocUrl ?: ""` 两级回退：本地书的正则存 `tocRule`，
    // 在线书的目录地址存 `tocUrl`，两者取到哪个用哪个。
    const initial = this.book.tocRule ?? this.book.tocUrl ?? '';
    this.currentRule = initial;
    this.selectedRule = initial;
    this.loadItems();
  }

  /** 读整本正文 → 交给 worker 逐条规则扫，算出「这条规则能切出几章」。 */
  private loadItems(): void {
    this.loading = true;
    const rules = appContainer().txtTocRule.getAll()
      .filter((rule: TxtTocRule) => rule.chapterRule.trim().length > 0);
    // 先把所有规则以 -1 占位放进列表，让列表立刻能画出来；
    // 上游 `loadRules` 同样先铺 totalCount = -1，再在后台逐条 replace。
    this.items = rules.map((rule: TxtTocRule): TocRulePreviewItem => {
      return { rule: rule, chapterCount: 0, totalCount: -1, chapterTitles: [] };
    });
    this.loading = false;
    const contentPath = this.book.contentPath ?? '';
    if (contentPath.length === 0) {
      // 上游 `loadRules`（TxtTocRulePreviewViewModel.kt:100-110）只在 `book == null` 时全 0；
      // 本地把「没有正文路径」当成 book == null 的等价条件——书存在但没有可读正文时同样算不出章数。
      this.items = this.items.map((item: TocRulePreviewItem): TocRulePreviewItem => {
        return { rule: item.rule, chapterCount: 0, totalCount: 0, chapterTitles: [] };
      });
      return;
    }
    this.runPreviewScan(contentPath, this.book.charset ?? 'utf-8', rules);
  }

  /**
   * 几十条规则 × 整本正文的扫描放到 taskpool worker 里，主线程只等结果。
   *
   * 早先的实现是在主线程分帧扫（每条规则按行切片、`setTimeout` 让下一片），
   * 一本 3MB 的书 × 27 条规则仍然把主线程占满，被 watchdog 判成 THREAD_BLOCK_6S。
   * worker 侧自己读文件解码，正文不进任务参数。
   */
  private async runPreviewScan(path: string, encoding: string, rules: TxtTocRule[]): Promise<void> {
    // 新一轮扫描：取消上一轮，序号 +1（对齐上游 `lazyComputeJob?.cancel()`）。
    this.scanSeq += 1;
    const seq: number = this.scanSeq;
    TocRulePreviewEngine.cancelActive();
    const patterns: string[] = rules.map((rule: TxtTocRule) => rule.chapterRule);
    const counts = await TocRulePreviewEngine.scan(path, encoding, patterns);
    if (seq !== this.scanSeq) {
      // 这一轮已被更新的扫描取代，结果作废。
      return;
    }
    if (counts.length !== rules.length) {
      // 扫描结果与规则数对不上属于内部错误：直接报出来，不要静默显示成 0 章
      // （上游 `computePreview` 的 catch 只兜单条规则的异常，不会把整批抹平）。
      this.onUnavailableAction('目录规则预览扫描失败，章数未统计');
      return;
    }
    this.items = rules.map((rule: TxtTocRule, index: number): TocRulePreviewItem => {
      const count = counts[index];
      const titles = count !== undefined ? count.chapterTitles : [];
      return {
        rule: rule,
        chapterCount: titles.length,
        totalCount: count !== undefined ? count.totalCount : 0,
        chapterTitles: titles
      };
    });
  }

  /** 按搜索词过滤后的规则列表，口径同上游 `filteredRules`。 */
  private visibleItems(): TocRulePreviewItem[] {
    const keyword = this.searchQuery.trim().toLowerCase();
    if (keyword.length === 0) {
      return this.items;
    }
    // 上游 `filteredRules`（TxtTocRulePreviewContract.kt:21-27）对 name / example / chapterRule
    // 三处都做 ignoreCase contains——按章规则正文也能搜到这条规则。
    return this.items.filter((item: TocRulePreviewItem) => {
      if (item.rule.name.toLowerCase().includes(keyword)) {
        return true;
      }
      const example = (item.rule.example ?? '').toLowerCase();
      if (example.includes(keyword)) {
        return true;
      }
      return item.rule.chapterRule.toLowerCase().includes(keyword);
    });
  }

  /** 卡片选中描边：这条规则就是当前选中的那条（上游比 `state.selectedRule`）。 */
  private isSelected(item: TocRulePreviewItem): boolean {
    return item.rule.chapterRule === this.selectedRule && this.selectedRule.length > 0;
  }

  /** 打开章节列表面板，对齐上游点卡片后的 `SelectRule` + `ShowChapterList`。 */
  private openChapterSheet(item: TocRulePreviewItem): void {
    this.sheetRuleId = item.rule.id;
    this.sheetVisible = true;
    this.sheetChapterTitles = item.chapterTitles;
    this.sheetTotalCount = item.totalCount < 0 ? 0 : item.totalCount;
    this.applySelectedRule(item.rule);
  }

  /** 当前面板对应的预览条目；规则被删或 id 失效时返回 undefined。 */
  private sheetItem(): TocRulePreviewItem | undefined {
    return this.items.find((item: TocRulePreviewItem) => item.rule.id === this.sheetRuleId);
  }

  /** 点卡片选中（上游 `SelectRule`）：只改 `selectedRule`，`currentRule` 保持书里那条不变。 */
  private async applySelectedRule(rule: TxtTocRule): Promise<void> {
    if (this.applying) {
      return;
    }
    this.selectedRule = rule.chapterRule;
  }

  /**
   * 点面板里的「应用」：把这条规则交给 Index 落库并重切目录，然后退回父页。
   *
   * 上游 `MainNavGraph.kt:1769-1778` 的 `onApplyRule = { rule ->
   * closeBookPage(backStack, route, BookPageResult.TxtTocRuleChosen(rule)) }`：
   * 预览页把规则当结果回传给父页（目录页走 `TocIntent.SaveTocRegex`、阅读页走
   * `ReadBookIntent.TocRegexResult`）并 pop 自己。本地父页就是 Index 的 `applyTocRule`，
   * 落库与重切目录都在那里完成，所以这里 await 完再 `onBack()`，退出时机与上游一致。
   */
  private async applyRule(rule: TxtTocRule): Promise<void> {
    if (this.applying) {
      return;
    }
    this.applying = true;
    this.sheetVisible = false;
    try {
      await this.onApplyRule(rule.chapterRule, rule.name);
    } finally {
      this.applying = false;
      this.onBack();
    }
  }

  /**
   * 打开规则编辑面板，对齐上游 `EditRule` 意图：
   * `RuleEditSheet(rule, title=txt_toc_rule, label1=chapter_rule, label2=example, label3=volume_rule)`。
   */
  private openRuleEditor(): void {
    const item = this.sheetItem();
    if (item === undefined) {
      this.onUnavailableAction('该规则已不存在');
      return;
    }
    this.sheetVisible = false;
    this.editingRule = item.rule;
    this.editName = item.rule.name;
    this.editChapterRule = item.rule.chapterRule;
    this.editExample = item.rule.example ?? '';
    this.editVolumeRule = item.rule.volumeRule;
    this.editMenuVisible = false;
  }

  private closeRuleEditor(): void {
    this.editingRule = undefined;
    this.editMenuVisible = false;
  }

  /**
   * 保存编辑，逐条对齐上游 `saveRuleAndRefresh`（TxtTocRulePreviewViewModel.kt:165-220）：
   * ① 名称与章节正则都不能为空；② 章节正则要能编译；③ 落库；
   * ④ 只重算被改这一条并把面板切到它（`activeSheet = ChapterList(refreshed)`）；
   * ⑤ 其余还没算出的规则重新起算。
   */
  private async saveEditedRule(): Promise<void> {
    const editing = this.editingRule;
    if (editing === undefined) {
      return;
    }
    const name = this.editName.trim();
    const chapterRule = this.editChapterRule.trim();
    if (name.length === 0 || chapterRule.length === 0) {
      this.onUnavailableAction('名称和章节正则不能为空');
      this.closeRuleEditor();
      return;
    }
    if (!appContainer().txtTocRule.isValidRegex(chapterRule, 'm')) {
      this.onUnavailableAction('正则格式无效');
      this.closeRuleEditor();
      return;
    }
    const volumeRule = this.editVolumeRule.trim();
    if (volumeRule.length > 0 && !appContainer().txtTocRule.isValidRegex(volumeRule, 'm')) {
      this.onUnavailableAction('分卷正则格式无效');
      this.closeRuleEditor();
      return;
    }
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.onUnavailableAction('无法访问本地数据，规则未保存');
      return;
    }
    const updated: TxtTocRule = {
      id: editing.id,
      name: name,
      chapterRule: chapterRule,
      volumeRule: volumeRule,
      example: this.editExample.length > 0 ? this.editExample : undefined,
      serialNumber: editing.serialNumber,
      enable: editing.enable
    };
    try {
      await appContainer().txtTocRule.save(context, updated);
    } catch (error) {
      this.onUnavailableAction(error instanceof Error ? error.message : '规则保存失败');
      return;
    }
    this.closeRuleEditor();
    // 上游 `saveRuleAndRefresh`：选中项如果就是被改这条，跟着换成新正则，否则保持原选中。
    if (this.selectedRule === editing.chapterRule) {
      this.selectedRule = updated.chapterRule;
    }
    // ④ 只重算被改这一条；⑤ 剩下的未算出规则重新起算。
    await this.refreshSingleRule(updated);
  }

  /** 重算单条规则并把面板切到刷新后的条目（上游 `computePreview(book, updatedRule)` + `ChapterList(refreshed)`）。 */
  private async refreshSingleRule(updated: TxtTocRule): Promise<void> {
    const contentPath = this.book.contentPath ?? '';
    const index = this.items.findIndex((item: TocRulePreviewItem) => item.rule.id === updated.id);
    if (index < 0) {
      return;
    }
    if (contentPath.length === 0) {
      const next = [...this.items];
      next[index] = { rule: updated, chapterCount: 0, totalCount: 0, chapterTitles: [] };
      this.items = next;
      this.sheetRuleId = updated.id;
      this.sheetVisible = true;
      this.sheetChapterTitles = [];
      this.sheetTotalCount = 0;
      return;
    }
    this.scanSeq += 1;
    const seq: number = this.scanSeq;
    TocRulePreviewEngine.cancelActive();
    const counts = await TocRulePreviewEngine.scan(contentPath, this.book.charset ?? 'utf-8',
      [updated.chapterRule]);
    if (seq !== this.scanSeq) {
      return;
    }
    const count = counts.length === 1 ? counts[0] : undefined;
    const titles = count !== undefined ? count.chapterTitles : [];
    const refreshed: TocRulePreviewItem = {
      rule: updated,
      chapterCount: titles.length,
      totalCount: count !== undefined ? count.totalCount : 0,
      chapterTitles: titles
    };
    const next = [...this.items];
    next[index] = refreshed;
    this.items = next;
    // 上游保存后把面板切到刷新后的条目，用户能立刻看到新正则切出多少章。
    this.sheetRuleId = updated.id;
    this.sheetVisible = true;
    this.sheetChapterTitles = titles;
    this.sheetTotalCount = refreshed.totalCount < 0 ? 0 : refreshed.totalCount;
    // ⑤ 其余还没算出的规则（totalCount < 0）重新起算。
    const remaining = next.filter((item: TocRulePreviewItem) => item.totalCount < 0);
    if (remaining.length > 0) {
      const rules = remaining.map((item: TocRulePreviewItem) => item.rule);
      const pendingSeq: number = this.scanSeq;
      const pending = await TocRulePreviewEngine.scan(contentPath, this.book.charset ?? 'utf-8',
        rules.map((rule: TxtTocRule) => rule.chapterRule));
      if (pendingSeq === this.scanSeq && pending.length === rules.length) {
        const merged = [...this.items];
        for (let offset = 0; offset < rules.length; offset++) {
          const target = rules[offset];
          const pendingCount = pending[offset];
          const pendingTitles = pendingCount !== undefined ? pendingCount.chapterTitles : [];
          const targetIndex = merged.findIndex((item: TocRulePreviewItem) => item.rule.id === target.id);
          if (targetIndex >= 0) {
            merged[targetIndex] = {
              rule: target,
              chapterCount: pendingTitles.length,
              totalCount: pendingCount !== undefined ? pendingCount.totalCount : 0,
              chapterTitles: pendingTitles
            };
          }
        }
        this.items = merged;
      }
    }
  }

  @Builder
  private TopBar() {
    Column() {
      Row() {
        Image($r('app.media.reader_back')).width(20).height(20).fillColor(this.themeColorTextSecondary)
          .width(36).onClick(() => this.onBack())
        Blank().layoutWeight(1)
        AppGlyph({ name: 'search', glyphSize: 19, tint: this.themeColorTextSecondary })
          .padding({ left: 8, right: 8 })
          .onClick(() => {
            // 上游切换走 `AnimatedVisibility`，本地必须包在 animateTo 里 transition 才会播。
            this.getUIContext().animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
              this.showSearch = !this.showSearch;
            });
            if (!this.showSearch) { this.searchQuery = ''; }
          })
          .accessibilityText('搜索')
        AppGlyph({ name: this.gridLayout ? 'list' : 'profileRule', glyphSize: 19,
          tint: this.themeColorTextSecondary })
          .padding({ left: 6, right: 6 })
          .onClick(() => this.gridLayout = !this.gridLayout)
          .accessibilityText(this.gridLayout ? '列表' : '网格')
        AppGlyph({ name: 'settings', glyphSize: 19, tint: this.themeColorTextSecondary })
          .padding({ left: 6, right: 8 })
          .onClick(() => this.onOpenManagePage())
          .accessibilityText('管理')
      }.width('100%').height(40 + this.appTopInset).padding({ left: 18, right: 18, top: this.appTopInset })
      Column() {
        Text('选择目录规则').fontSize(HEADLINE_MEDIUM).fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary).width('100%')
        Text('选择规则预览章节').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').margin({ top: 4 })
      }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 10 })

      if (this.showSearch) {
        // 上游 `bottomContent = AnimatedVisibility(expandVertically + fadeIn / shrinkVertically + fadeOut)`
        // 包一个 `SearchBar`（`TxtTocRulePreviewScreen.kt:222-232`）；本地用 transition 表达同一进出场。
        Column() {
          SearchBar({
            query: this.searchQuery,
            placeholder: '搜索目录规则',
            showClear: this.searchQuery.length > 0,
            clearLabel: '清除',
            onQueryChange: (value: string) => this.searchQuery = value,
            onSearch: (_value: string) => {},
            onClear: () => this.searchQuery = ''
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 4, bottom: 2 })
        .transition(TransitionEffect.asymmetric(
          TransitionEffect.OPACITY.animation({ duration: 200, curve: Curve.EaseOut })
            .combine(TransitionEffect.scale({ x: 1, y: 0.6, centerY: '0%' }).animation({ duration: 200, curve: Curve.EaseOut })),
          TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.EaseIn })
            .combine(TransitionEffect.scale({ x: 1, y: 0.6, centerY: '0%' }).animation({ duration: 160, curve: Curve.EaseIn }))
        ))
      }
    }.width('100%')
  }

  /**
   * 计数徽章：`totalCount < 0` 时显示进度圈，否则显示「N 章」。
   * 徽章样式对齐上游 `Surface(RoundedCornerShape(12.dp), primaryContainer α0.85)`。
   */
  @Builder
  private CountBadge(totalCount: number) {
    Row() {
      if (totalCount < 0) {
        // 上游 `Modifier.size(16.dp).padding(4.dp)`，可视圈径 16dp 减去内边距后约 8dp，这里按外框 16 对齐。
        LoadingProgress().width(16).height(16).color(this.themeColorAccent)
      } else {
        Text(`${totalCount} 章`).fontSize(LABEL_SMALL).fontColor('#1B1C22')
      }
    }
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .backgroundColor('#D6DEF8').borderRadius(12)
  }

  /**
   * 网格卡片，对齐上游 `RulePreviewCard`：
   * 名字两行、示例两行、右下角计数徽章；选中 1.5vp 强调色描边。
   */
  @Builder
  private RuleCard(item: TocRulePreviewItem) {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // 上游 `titleSmall`（LegadoTheme.kt 的 titleSmall = 14sp + Medium）。
        Text(item.rule.name).fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if ((item.rule.example ?? '').length > 0) {
          // 上游 `bodySmall` + onSurfaceVariant。
          Text(item.rule.example ?? '').fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%').margin({ top: 4 })
        }
      }.width('100%').alignItems(HorizontalAlign.Start)
        // 底部留出徽章高度，避免示例文字被徽章压住（上游 padding(12.dp).padding(bottom = 28.dp)）。
        .padding({ left: 12, right: 12, top: 12, bottom: 28 })
      Row() {
        this.CountBadge(item.totalCount);
      }.margin({ right: 8, bottom: 8 })
    }
      .width('100%').height(120)
      // 上游 `GlassCard`：容器色 surfaceContainer、默认无描边，只有选中态挂 1.5vp primary 边框
      // （`RulePreviewCard` 的 `border = if (isSelected) BorderStroke(1.5.dp, primary) else BorderStroke(0.5.dp, Transparent)`）。
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : this.themeColorSurfaceContainer)
      .backgroundImage(this.themeItemBackground.length > 0
        ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      .borderRadius(16)
      .border({
        width: this.isSelected(item) ? 1.5 : 0,
        color: this.themeColorAccent
      })
      .onClick(() => this.openChapterSheet(item))
  }

  /** 列表行，对齐上游 `RulePreviewListItem`：名字一行 + 示例一行 + 右侧计数徽章。 */
  @Builder
  private RuleRow(item: TocRulePreviewItem) {
    Row() {
      Column() {
        // 上游 `bodyLarge`（17sp）。
        Text(item.rule.name).fontSize(BODY_LARGE).fontColor(this.themeColorTextPrimary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
        if ((item.rule.example ?? '').length > 0) {
          // 上游 `bodySmall`（12sp）+ onSurfaceVariant。
          Text(item.rule.example ?? '').fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%').margin({ top: 2 })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Row() {
        this.CountBadge(item.totalCount);
      }.margin({ left: 12 })
    }
      .width('100%').padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : this.themeColorSurfaceContainer)
      .backgroundImage(this.themeItemBackground.length > 0
        ? `file://${this.themeItemBackground}` : $r('app.media.transparent_pixel'), ImageRepeat.NoRepeat)
      .borderRadius(12)
      .border({
        width: this.isSelected(item) ? 1.5 : 0,
        color: this.themeColorAccent
      })
      .onClick(() => this.openChapterSheet(item))
  }

  /**
   * 章节列表面板，对齐上游 `TxtTocRulePreviewScreen.kt:112-139`：
   * `AppModalBottomSheet(title = 规则名, startAction = TopBarActionButton(Edit), endAction = TopBarActionButton(Check))`。
   * 本地 bindSheet 没有 startAction/endAction 槽，改成自绘标题栏：左「编辑」、中标题、右「应用」。
   */
  @Builder
  private ChapterListSheet() {
    Column() {
      Row() {
        // startAction：编辑这条规则（上游 `TxtTocRulePreviewIntent.EditRule`）。
        Row() {
          Image($r('app.media.reader_menu_edit')).width(20).height(20)
            .fillColor(this.themeColorTextSecondary)
        }
        .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
        .accessibilityText('编辑')
        .onClick(() => this.openRuleEditor())
        Text(this.sheetItem() !== undefined ? (this.sheetItem() as TocRulePreviewItem).rule.name : '')
          .fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
          .layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 8, right: 8 })
        // endAction：应用这条规则（上游 `TxtTocRulePreviewIntent.ApplyRule`）。
        Row() {
          Image($r('app.media.app_check')).width(20).height(20)
            .fillColor(this.applying ? this.themeColorTextTertiary : this.themeColorAccent)
        }
        .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
        .enabled(!this.applying)
        .accessibilityText('应用')
        .onClick(() => {
          const matched = this.sheetItem();
          if (matched !== undefined && !this.applying) {
            this.applyRule(matched.rule);
          }
        })
      }.width('100%').padding({ left: 8, right: 8, top: 8, bottom: 4 })
      Text(`${this.sheetTotalCount} 章`).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 18, right: 18, bottom: 10 })
      // 上游 `ChapterListSheetContent` 的 `FastScrollLazyColumn(fillMaxWidth.heightIn(max = 400.dp))`：
      // 章节列表自己封顶 400dp，面板高度不随章节数增长。
      List() {
        ForEach(this.sheetChapterTitles, (title: string, index: number) => {
          ListItem() {
            // 上游 `bodyMedium` + padding(vertical = 8.dp, horizontal = 4.dp)。
            Text(title).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').padding({ left: 4, right: 4, top: 8, bottom: 8 })
          }
        }, (title: string, index: number) => `${index}-${title}`)
        if (this.sheetChapterTitles.length >= appContainer().book.previewChapterLimit) {
          ListItem() {
            Text('仅预览前 500 章').fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
              .width('100%').padding({ left: 18, right: 18, top: 8, bottom: 8 })
          }
        }
      }.constraintSize({ maxHeight: 400 }).width('100%')
        .padding({ bottom: 16 })
    }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
  }

  /**
   * 规则编辑弹层，对齐上游通用 `RuleEditSheet`（`ui/widget/components/rules/RuleEditSheet.kt`）：
   * 标题 + 左「关闭」+ 右「更多（复制 / 粘贴）」三个顶栏动作，四个输入框
   * （名称 / 章节正则 / 示例 / 分卷正则），右下角保存。
   */
  @Builder
  private RuleEditSheet() {
    Column() {
      Row() {
        // startAction：关闭（上游 `MediumTonalButton(Close)`）。
        Row() {
          AppGlyph({ name: 'profileClose', glyphSize: 20, tint: this.themeColorTextSecondary })
        }
        .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
        .backgroundColor(this.themeColorSurfaceTertiary)
        .accessibilityText('关闭')
        .onClick(() => this.closeRuleEditor())
        Text('TXT 目录规则').fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1).textAlign(TextAlign.Center)
        // endAction：更多（上游 `MediumTonalButton(MoreVert)` + `RoundDropdownMenu(copy_rule / paste_rule)`）。
        Row() {
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
        }
        .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
        .backgroundColor(this.themeColorSurfaceTertiary)
        .accessibilityText('更多')
        // 上游 `RuleEditSheet` 的 `RoundDropdownMenu` 两项（`RuleEditSheet.kt:159-183`）：
        // 复制规则 / 粘贴规则。预览页传的 `onCopy` 是 no-op、`onPaste` 返回 null，
        // 所以这两项在预览页只渲染不改变内容——按同一口径实现。
        .bindMenu([
          {
            value: '复制规则',
            action: () => {
              // 上游 `onCopy = { /* no-op */ }`。
              this.editMenuVisible = false;
            }
          },
          {
            value: '粘贴规则',
            action: () => {
              // 上游 `onPaste = { null }`：没有可粘贴内容，四个输入框保持原样。
              this.editMenuVisible = false;
            }
          }
        ])
      }.width('100%').padding({ left: 8, right: 8, top: 8, bottom: 8 })
      Scroll() {
        Column({ space: 8 }) {
          this.EditField('名称', this.editName, '输入规则名称', (value: string) => this.editName = value)
          this.EditField('章节规则', this.editChapterRule, '章节标题正则', (value: string) => this.editChapterRule = value)
          this.EditField('示例', this.editExample, '示例章节名', (value: string) => this.editExample = value)
          this.EditField('分卷规则', this.editVolumeRule, '可选，分卷正则', (value: string) => this.editVolumeRule = value)
        }.width('100%').padding({ left: 16, right: 16, bottom: 16 })
      }
      .layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
      Row() {
        Blank()
        // 上游右下角 `AppFloatingActionButton(Save)`。
        Row() {
          AppGlyph({ name: 'profileSave', glyphSize: 20, tint: this.themeColorTextPrimary })
        }
        .width(44).height(44).justifyContent(FlexAlign.Center).borderRadius(22)
        .backgroundColor(this.themeColorAccent)
        .accessibilityText('保存')
        .onClick(() => { this.saveEditedRule(); })
      }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 18 })
    }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
  }

  /** 编辑弹层里的单个输入框：上标签、下输入框（对齐上游 `AppTextField` 的 label + placeholder）。 */
  @Builder
  private EditField(label: string, value: string, placeholder: string, onChange: (value: string) => void) {
    Column() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').margin({ bottom: 4 })
      TextInput({ text: value, placeholder: placeholder })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(this.themeColorSurfaceTertiary)
        .borderRadius(12)
        .width('100%')
        .onChange((next: string) => onChange(next))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      this.TopBar();
      // 章节列表面板挂在内层 Stack、编辑面板挂在外层 Column：ArkUI 一个节点只能挂一个
      // bindSheet，两处都挂同一节点时只有后者生效（实测章节面板打不开）。
      Stack({ alignContent: Alignment.Bottom }) {
        Column() {
          if (this.loading) {
            Column() {
              LoadingProgress().width(32).height(32).color(this.themeColorAccent)
            }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
          } else if (this.visibleItems().length === 0) {
            Column() {
              Text('没有匹配的目录规则').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
            }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
          } else if (this.gridLayout) {
            Grid() {
              ForEach(this.visibleItems(), (item: TocRulePreviewItem) => {
                GridItem() {
                  this.RuleCard(item);
                }
              }, (item: TocRulePreviewItem) => `${item.rule.id}`)
            }.edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
            .columnsTemplate('1fr 1fr')
            .columnsGap(8)
            .rowsGap(8)
            .padding({ left: 16, right: 16, top: 4, bottom: 16 })
            .layoutWeight(1)
            .width('100%')
          } else {
            List({ space: 4 }) {
              ForEach(this.visibleItems(), (item: TocRulePreviewItem) => {
                ListItem() {
                  this.RuleRow(item);
                }
              }, (item: TocRulePreviewItem) => `${item.rule.id}`)
            }
            .listDirection(Axis.Vertical)
            .padding({ left: 16, right: 16, top: 4, bottom: 16 })
            .layoutWeight(1)
            .width('100%')
          }
        }
        .width('100%').layoutWeight(1)
        .bindSheet(this.sheetVisible, this.ChapterListSheet(), {
          height: 520,
          dragBar: true,
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          onDisappear: () => this.sheetVisible = false
        })
      }
      .width('100%').layoutWeight(1)
    }
      .width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
      // 上游编辑面板是独立一层 `RuleEditSheet`（`TxtTocRulePreviewScreen.kt:142-178`），
      // 与章节面板不同时存在：`EditRule` 意图里先 `activeSheet = null` 再 `editingRule = rule`。
      .bindSheet(this.editingRule !== undefined, this.RuleEditSheet(), {
        height: 560,
        dragBar: true,
        showClose: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => this.closeRuleEditor()
      })
  }
}
