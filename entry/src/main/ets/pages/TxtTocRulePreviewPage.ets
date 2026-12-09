/**
 * 目录规则预览页，对齐上游 `ui/book/toc/rule/preview/TxtTocRulePreviewScreen.kt`（468 行）。
 *
 * 上游从目录页菜单进「选择目录规则」，每张卡片右下角显示这条规则能把当前书切成多少章，
 * 点开卡片能看到前 500 章标题，选好直接应用（写回 book.tocUrl 并重切目录）。
 *
 * **本页已改成容器驱动**：所有状态与动作都走 `TxtTocRulePreviewViewModel`，
 * 页面只剩渲染、草稿输入框和「应用规则」这一处需要父页配合的副作用。
 * 上游的 11 支 intent 与 3 支 effect 一一对应，页面不再自己读仓储、不再自己算章数。
 *
 * 与上游的三处形态差异（写进 docs/parity/TXT-READER.md 的差异说明）：
 * 1. 上游卡片计数是异步逐条算、未算出时显示进度圈；本地保留同样的 `-1 = 未算出` 占位与进度圈，
 *    但整批扫描一次性交给 taskpool worker（见 `TocRulePreviewEngine`），主线程只等结果。
 * 2. 上游编辑规则走独立 `RuleEditSheet`；本地复用同一套四字段弹层，草稿留在页面（对齐
 *    `RuleEditSheet` 内部的 `remember` 草稿），点保存才发 `SaveRule` 交给容器落库。
 * 3. 上游应用规则走 `BookPageResult` 回传到目录页；本地由 effect `ApplyRule` 交给 Index 落库并重切。
 */
import { AppGlyph } from '../components/AppGlyph';
import { Book } from '../model/Book';
import { TxtTocRule } from '../model/TxtTocRule';
import { SearchBar } from '../components/booksource/SearchBar';
import { BODY_LARGE, BODY_MEDIUM, BODY_SMALL, HEADLINE_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import {
  TocRulePreviewItem,
  TxtTocRulePreviewEffect,
  TxtTocRulePreviewIntent,
  TxtTocRulePreviewUiState,
  emptyTxtTocRulePreviewUiState,
  txtTocRulePreviewFilteredRules,
  txtTocRulePreviewIntentApplyRule,
  txtTocRulePreviewIntentDismissEditDialog,
  txtTocRulePreviewIntentDismissSheet,
  txtTocRulePreviewIntentEditRule,
  txtTocRulePreviewIntentOpenManagePage,
  txtTocRulePreviewIntentSaveRule,
  txtTocRulePreviewIntentSelectRule,
  txtTocRulePreviewIntentShowChapterList,
  txtTocRulePreviewIntentToggleLayout,
  txtTocRulePreviewIntentToggleSearch,
  txtTocRulePreviewIntentUpdateSearchQuery
} from '../domain/contract/TxtTocRulePreviewContract';
import { TxtTocRulePreviewViewModel } from '../viewmodel/TxtTocRulePreviewViewModel';
import { Strings } from '../lib/Strings';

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

  /** 容器推来的整份状态（上游 `TxtTocRulePreviewUiState`）。 */
  @State uiState: TxtTocRulePreviewUiState = emptyTxtTocRulePreviewUiState();
  /**
   * 两个半模态的开关。
   *
   * `bindSheet(isShow, ...)` 的第一个参数必须是**可观察的状态变量**：写成
   * `this.sheetItem() !== undefined` 这种函数调用时，状态变了 ArkUI 不会重新求值，
   * 面板永远弹不出来（实测点卡片无反应）。所以在 stateSink 里把它们算成布尔字段。
   */
  @State sheetVisible: boolean = false;
  @State editVisible: boolean = false;
  /** 正在应用规则，防重入（上游 `TxtTocRulePreviewViewModel.applyingRule` 的界面侧等价物）。 */
  @State applying: boolean = false;

  // ---- 编辑弹层草稿：对齐上游 `RuleEditSheet` 内部的 `remember`，点保存才交给容器 ----
  @State editName: string = '';
  @State editChapterRule: string = '';
  @State editExample: string = '';
  @State editVolumeRule: string = '';
  /** 编辑面板的复制/粘贴菜单是否展开（上游 RuleEditSheet 的 MoreVert 下拉）。 */
  @State editMenuVisible: boolean = false;

  private model: TxtTocRulePreviewViewModel | undefined = undefined;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: TxtTocRulePreviewViewModel = new TxtTocRulePreviewViewModel();
    this.model = model;
    model.bindStateSink((state: TxtTocRulePreviewUiState): void => {
      this.uiState = state;
      // 面板开关必须在这里算成独立的 @State 布尔量，见字段注释。
      // 章节面板与编辑面板共用一个半模态，任一有效就开着。
      const sheet = state.activeSheet;
      this.editVisible = state.editingRule !== undefined;
      this.sheetVisible = this.editVisible || (sheet !== undefined && sheet.kind === 'ChapterList');
    });
    model.bindEffectSink((effect: TxtTocRulePreviewEffect): void => {
      this.handleEffect(effect);
    });
    // 上游 `currentTocRegex ?: book?.tocUrl ?: ""` 两级回退：本地书的正则存 `tocRule`，
    // 在线书的目录地址存 `tocUrl`，两者取到哪个用哪个。
    model.initialize(context, this.book, this.book.tocRule ?? this.book.tocUrl ?? '');
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: TxtTocRulePreviewIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 三支 effect：`ShowToast` 交给父页提示，`OpenManagePage` 跳管理页，`ApplyRule` 落库后退出。 */
  private handleEffect(effect: TxtTocRulePreviewEffect): void {
    if (effect.kind === 'ShowToast') {
      this.onUnavailableAction(effect.textValue);
    } else if (effect.kind === 'OpenManagePage') {
      this.onOpenManagePage();
    } else if (effect.kind === 'ApplyRule') {
      this.applyRule(effect.textValue);
    }
  }

  // ---- 状态派生 ----

  private visibleItems(): TocRulePreviewItem[] {
    return txtTocRulePreviewFilteredRules(this.uiState);
  }

  /** 卡片选中描边：这条规则就是当前选中的那条（上游比 `state.selectedRule`）。 */
  private isSelected(item: TocRulePreviewItem): boolean {
    return item.rule.chapterRule === this.uiState.selectedRule && this.uiState.selectedRule.length > 0;
  }

  /** 章节列表面板当前对应的预览条目；面板未打开或条目失效时返回 undefined。 */
  private sheetItem(): TocRulePreviewItem | undefined {
    const sheet = this.uiState.activeSheet;
    if (sheet === undefined || sheet.kind !== 'ChapterList') {
      return undefined;
    }
    return sheet.item;
  }

  /**
   * 点卡片：上游 `TxtTocRulePreviewScreen.kt` 的卡片 `onClick` 同时发两个 intent
   * —— `SelectRule(item.rule.chapterRule)` 与 `ShowChapterList(item)`。
   */
  private openChapterSheet(item: TocRulePreviewItem): void {
    this.dispatch(txtTocRulePreviewIntentSelectRule(item.rule.chapterRule));
    this.dispatch(txtTocRulePreviewIntentShowChapterList(item));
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
  private async applyRule(chapterRule: string): Promise<void> {
    if (this.applying) {
      return;
    }
    const item: TocRulePreviewItem | undefined = this.sheetItem();
    const ruleName: string = item !== undefined ? item.rule.name : '';
    this.applying = true;
    try {
      await this.onApplyRule(chapterRule, ruleName);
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
    const item: TocRulePreviewItem | undefined = this.sheetItem();
    if (item === undefined) {
      this.onUnavailableAction('该规则已不存在');
      return;
    }
    this.editName = item.rule.name;
    this.editChapterRule = item.rule.chapterRule;
    this.editExample = item.rule.example ?? '';
    this.editVolumeRule = item.rule.volumeRule;
    this.editMenuVisible = false;
    // 容器里 `EditRule` 会先 `activeSheet = undefined` 再 `editingRule = rule`，两个面板不同时存在；
    // 本地两者共用一个半模态（见 `ActiveSheet`），直接发一次即可，不会互相吞。
    this.dispatch(txtTocRulePreviewIntentEditRule(item.rule));
  }

  private closeRuleEditor(): void {
    this.editMenuVisible = false;
    this.dispatch(txtTocRulePreviewIntentDismissEditDialog());
  }

  /**
   * 保存编辑：把四个输入框的草稿组成一条规则发 `SaveRule`。
   * 校验与落库全在容器 `saveRuleAndRefresh` 里（对齐上游），这里不做二次判断，
   * 否则会出现「页面先报错、容器再报一次」的双重提示。
   */
  private saveEditedRule(): void {
    const editing: TxtTocRule | undefined = this.uiState.editingRule;
    if (editing === undefined) {
      return;
    }
    const example: string = this.editExample;
    const updated: TxtTocRule = {
      id: editing.id,
      name: this.editName.trim(),
      chapterRule: this.editChapterRule.trim(),
      volumeRule: this.editVolumeRule.trim(),
      example: example.length > 0 ? example : undefined,
      serialNumber: editing.serialNumber,
      enable: editing.enable
    };
    this.dispatch(txtTocRulePreviewIntentSaveRule(updated));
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
              this.dispatch(txtTocRulePreviewIntentToggleSearch());
            });
          })
          .accessibilityText(Strings.get('search'))
        AppGlyph({ name: this.uiState.isGridLayout ? 'list' : 'profileRule', glyphSize: 19,
          tint: this.themeColorTextSecondary })
          .padding({ left: 6, right: 6 })
          .onClick(() => this.dispatch(txtTocRulePreviewIntentToggleLayout()))
          .accessibilityText(this.uiState.isGridLayout ? Strings.get('list') : Strings.get('grid'))
        AppGlyph({ name: 'settings', glyphSize: 19, tint: this.themeColorTextSecondary })
          .padding({ left: 6, right: 8 })
          .onClick(() => this.dispatch(txtTocRulePreviewIntentOpenManagePage()))
          .accessibilityText(Strings.get('manage'))
      }.width('100%').height(40 + this.appTopInset).padding({ left: 18, right: 18, top: this.appTopInset })
      Column() {
        Text(Strings.get('select_toc_rule')).fontSize(HEADLINE_MEDIUM).fontWeight(FontWeight.Bold)
          .fontColor(this.themeColorTextPrimary).width('100%')
        Text('选择规则预览章节').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').margin({ top: 4 })
      }.width('100%').padding({ left: 18, right: 18, top: 8, bottom: 10 })

      if (this.uiState.showSearch) {
        // 上游 `bottomContent = AnimatedVisibility(expandVertically + fadeIn / shrinkVertically + fadeOut)`
        // 包一个 `SearchBar`（`TxtTocRulePreviewScreen.kt:222-232`）；本地用 transition 表达同一进出场。
        Column() {
          SearchBar({
            query: this.uiState.searchQuery,
            placeholder: '搜索目录规则',
            showClear: this.uiState.searchQuery.length > 0,
            clearLabel: Strings.get('clear'),
            onQueryChange: (value: string) => this.dispatch(txtTocRulePreviewIntentUpdateSearchQuery(value)),
            onSearch: (_value: string) => {},
            onClear: () => this.dispatch(txtTocRulePreviewIntentUpdateSearchQuery(''))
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
        .accessibilityText(Strings.get('edit'))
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
        .accessibilityText(Strings.get('theme_manage_apply'))
        .onClick(() => {
          if (!this.applying) {
            this.dispatch(txtTocRulePreviewIntentApplyRule());
          }
        })
      }.width('100%').padding({ left: 8, right: 8, top: 8, bottom: 4 })
      Text(`${this.sheetItem() !== undefined ? (this.sheetItem() as TocRulePreviewItem).totalCount : 0} 章`)
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ left: 18, right: 18, bottom: 10 })
      // 上游 `ChapterListSheetContent` 的 `FastScrollLazyColumn(fillMaxWidth.heightIn(max = 400.dp))`：
      // 章节列表自己封顶 400dp，面板高度不随章节数增长。
      List() {
        ForEach(this.sheetChapters(), (title: string, index: number) => {
          ListItem() {
            // 上游 `bodyMedium` + padding(vertical = 8.dp, horizontal = 4.dp)。
            Text(title).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%').padding({ left: 4, right: 4, top: 8, bottom: 8 })
          }
        }, (title: string, index: number) => `${index}-${title}`)
        if (this.sheetChapters().length >= appContainer().book.previewChapterLimit) {
          ListItem() {
            Text('仅预览前 500 章').fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary)
              .width('100%').padding({ left: 18, right: 18, top: 8, bottom: 8 })
          }
        }
      }.constraintSize({ maxHeight: 400 }).width('100%')
        .padding({ bottom: 16 })
    }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
  }

  /** 面板里要画的章节名（上游 `activeSheet.item.chapters`）。 */
  private sheetChapters(): string[] {
    const item: TocRulePreviewItem | undefined = this.sheetItem();
    return item !== undefined ? item.chapters : [];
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
        .accessibilityText(Strings.get('close'))
        .onClick(() => this.closeRuleEditor())
        Text('TXT 目录规则').fontSize(TITLE_SMALL).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1).textAlign(TextAlign.Center)
        // endAction：更多（上游 `MediumTonalButton(MoreVert)` + `RoundDropdownMenu(copy_rule / paste_rule)`）。
        Row() {
          AppGlyph({ name: 'more', glyphSize: 20, tint: this.themeColorTextSecondary })
        }
        .width(40).height(40).justifyContent(FlexAlign.Center).borderRadius(20)
        .backgroundColor(this.themeColorSurfaceTertiary)
        .accessibilityText(Strings.get('more'))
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
            value: Strings.get('paste_rule'),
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
          this.EditField(Strings.get('example'), this.editExample, '示例章节名', (value: string) => this.editExample = value)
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
        .accessibilityText(Strings.get('save'))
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
          if (this.uiState.loading) {
            Column() {
              LoadingProgress().width(32).height(32).color(this.themeColorAccent)
            }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
          } else if (this.visibleItems().length === 0) {
            Column() {
              Text('没有匹配的目录规则').fontSize(TITLE_SMALL).fontColor(this.themeColorTextTertiary)
            }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
          } else if (this.uiState.isGridLayout) {
            Grid() {
              ForEach(this.visibleItems(), (item: TocRulePreviewItem) => {
                GridItem() {
                  this.RuleCard(item);
                }
              }, (item: TocRulePreviewItem) => `${item.rule.id}-${item.totalCount}-${item.rule.name}`)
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
              }, (item: TocRulePreviewItem) => `${item.rule.id}-${item.totalCount}-${item.rule.name}`)
            }
            .listDirection(Axis.Vertical)
            .padding({ left: 16, right: 16, top: 4, bottom: 16 })
            .layoutWeight(1)
            .width('100%')
          }
        }
        .width('100%').layoutWeight(1)
        // 上游两个面板是同一个 `ModalBottomSheet` 的两种内容（`TxtTocRulePreviewScreen.kt:112-178`），
        // 不同时存在。本地若挂两个 `bindSheet`，第二个会被 ArkUI 吞掉（实测点「编辑」后
        // 两个面板都不出现），所以合成一个：`sheetVisible` 管开关，内容按 state 二选一。
        .bindSheet(this.sheetVisible, this.ActiveSheet(), {
          height: this.editVisible ? 560 : 520,
          dragBar: true,
          showClose: false,
          backgroundColor: this.themeColorSurfaceTertiary,
          onDisappear: () => {
            this.dispatch(txtTocRulePreviewIntentDismissSheet());
            this.dispatch(txtTocRulePreviewIntentDismissEditDialog());
          }
        })
      }
      .width('100%').layoutWeight(1)
    }
      .width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent
        : (this.themePureBlack ? '#000000' : this.themeColorSurfacePrimary))
  }

  /**
   * 半模态内容：章节列表与规则编辑二选一（上游同一个 `ModalBottomSheet` 换内容）。
   * 两者在 state 上互斥（`EditRule` 先清 `activeSheet`），所以这里按 `editingRule` 优先。
   */
  @Builder
  private ActiveSheet() {
    if (this.uiState.editingRule !== undefined) {
      this.RuleEditSheet()
    } else {
      this.ChapterListSheet()
    }
  }
}
