// 书源登录底部弹层（对齐上游 SourceLoginSheets.kt:59-106 的 SourceLoginSheetHost）。
//
// 上游形态（现取自 bba5c64）：
//   MainNavGraph.kt:390-408 登录是模态路由（ModalOverlaySceneStrategy.modalOverlay()），
//   不是整页；Host 在同一条模态壳里按 state 切三态：
//     :66-77  loading → AppModalBottomSheet(title=login「登录」) + Box(heightIn min 160) + CircularProgressIndicator
//     :79-83  Web     → SourceLoginWebSheet（:276-302：title=state.title、endAction=Check、
//                       contentPaddingEnabled=false、sheetGesturesEnabled=false、Box(heightIn min 520)）
//     :85     Form    → SourceLoginFormSheet（:114-191：title=state.title、startAction=MoreVert 菜单、
//                       endAction=Check、行按 calculateFlexRows 排布、spacedBy8、底部 padding 24）
//   标题文案 state.title = getString(R.string.login_source, tag)（SourceLoginViewModel.kt:154），
//   中文为「登录 %s」（values-zh-rCN/strings.xml）。
//
// 本文件是**纯视图**：状态全部来自 `SourceLoginViewModel`（`viewmodel/SourceLoginViewModel.ets`），
// 交互只发 `SourceLoginIntent`。唯一留在页面的是两样东西：
//   1. 行内 span 排版（上游 `SourceLoginSheets.kt:145-170` 的 calculateFlexRows 也在 UI 层算）；
//   2. WebView 的 SDK 属性设置（上游在 `SourceLoginWebView` 里直接设 WebSettings）。
//
// 本地用 bindSheet 承载同一条壳：bindSheet 的 dragBar 即上游 BottomSheetDefaults.DragHandle，
// 标题与两侧动作用自绘的 header（ArkUI 的 SheetOptions 只有 title 文案位，没有 action 槽位）。
import { webview } from '@kit.ArkWeb';
import { pasteboard } from '@kit.BasicServicesKit';
import { CacheManager } from '../../data/repository/CacheManager';
import { BookSourceLoginCoordinator } from '../../bookSource/BookSourceLoginCoordinator';
import { BODY_MEDIUM, BODY_SMALL, HEADLINE_SMALL, LABEL_LARGE, LABEL_MEDIUM, TITLE_MEDIUM } from '../typography/TypographyTokens';
import { UiMenuItem, UiMenuPanel } from '../UiMenu';
import { AppGlyph, AppGlyphName } from '../AppGlyph';
import { MarkdownIntro } from '../MarkdownIntro';
import { AppLog, AppLogEntry } from '../../lib/AppLog';
import { appContainer } from '../../di/AppContainer';
import { Book, BookChapter } from '../../model/Book';
import {
  LoginRowUi,
  SourceLoginEffect,
  SourceLoginIntent,
  SourceLoginMode,
  SourceLoginSheet as SourceLoginSheetState,
  SourceLoginType,
  SourceLoginUiState,
  emptySourceLoginUiState,
  sourceLoginIntentBack,
  sourceLoginIntentConfirm,
  sourceLoginIntentDeleteLoginHeader,
  sourceLoginIntentDismissSheet,
  sourceLoginIntentInitialize,
  sourceLoginIntentRunAction,
  sourceLoginIntentShowLoginHeader,
  sourceLoginIntentShowLog,
  sourceLoginIntentValueChanged,
  sourceLoginIntentValueCommitted,
  sourceLoginIntentWebPageFinished,
  sourceLoginIntentWebPageStarted,
  sourceLoginIntentWebProgressChanged
} from '../../domain/contract/SourceLoginContract';
import { SourceLoginViewModel } from '../../viewmodel/SourceLoginViewModel';
import { Strings } from '../../lib/Strings';

/** 一行的排版结果：这一行有哪些控件、各自占几列（列数和恒为 6）。 */
class SpanRow {
  items: LoginRowUi[] = [];
  spans: number[] = [];
  constructor(items: LoginRowUi[], spans: number[]) {
    this.items = items;
    this.spans = spans;
  }
}

/**
 * button / toggle / select 三类登录控件的壳，照上游 ExploreKindItem.kt:46-145：
 * GlassCard(cornerRadius 12dp, containerColor=surface) 包一层 Box(fillMaxWidth,
 * heightIn(min), padding vertical 8)，文字 labelMediumEmphasized 居中、右侧 trailingIcon
 * 14dp 贴 CenterEnd（文字右侧让出 18dp）。三者只有 trailingIcon 与点击行为不同：
 * button=KeyboardArrowRight 执行 action、toggle=Refresh 循环 chars、select=UnfoldMore 弹菜单。
 * 抽成独立 @Component 是为了点击后 @Prop 变化能真的刷新（@Builder 按值传参不重建）。
 */
@Component
struct LoginKindItem {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FDFBFF';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C4C6D0';

  @Prop label: string = '';
  /** 空串表示不画尾部图标。 */
  @Prop glyphName: string = '';
  /** 上游 textAlign：justifySelf === 'right' 时文字靠右。 */
  @Prop alignEnd: boolean = false;
  @Prop itemEnabled: boolean = true;
  /** 非空表示 select 型：点击弹选项菜单，而不是直接执行 action。 */
  @Prop options: string[] = [];
  onItemClick: () => void = () => {};
  onOptionPick: (option: string) => void = (_option: string) => {};

  @State private menuVisible: boolean = false;

  private optionItems(): UiMenuItem[] {
    const list: UiMenuItem[] = [];
    for (const option of this.options) {
      list.push({ key: option, title: option });
    }
    return list;
  }

  @Builder OptionMenu() {
    UiMenuPanel({
      items: this.optionItems(),
      panelWidth: 200,
      onSelect: (key: string) => {
        this.menuVisible = false;
        this.onOptionPick(key);
      }
    })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 上游 KindText：Box(fillMaxWidth, heightIn(min), padding vertical 8) 里文字 fillMaxWidth
      // 居中（有 trailingIcon 时 padding end 18dp 让位），图标绝对贴在 CenterEnd + padding end 8dp。
      Text(this.label)
        .fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(this.alignEnd ? TextAlign.End : TextAlign.Center)
        .width('100%')
        .padding({ left: 12, right: this.glyphName.length > 0 ? 30 : 12 })
      if (this.glyphName.length > 0) {
        Row() {
          AppGlyph({
            name: this.glyphName as AppGlyphName,
            glyphSize: 14,
            tint: this.themeColorOutlineVariant
          })
        }
        .width('100%')
        .padding({ right: 8 })
        .justifyContent(FlexAlign.End)
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 44 })
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(12)
    .opacity(this.itemEnabled ? 1 : 0.38)
    .accessibilityText(this.label)
    .onClick(() => {
      if (!this.itemEnabled) { return; }
      if (this.options.length > 0) {
        this.menuVisible = true;
      } else {
        this.onItemClick();
      }
    })
    .bindPopup(this.menuVisible, {
      builder: () => { this.OptionMenu(); },
      placement: Placement.Bottom,
      enableArrow: false,
      autoCancel: true,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.menuVisible = false; }
      }
    })
  }
}

@Component
export struct SourceLoginSheet {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FDFBFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#FFFFFF';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;

  /** 显隐由调用方（Index）持有，与上游 modalOverlay 的进出一一对应。 */
  @Link visible: boolean;
  /** 换源时要重跑 initialize，否则沿用上一次的表单项与模式。 */
  @Prop @Watch('onSourceUrlChanged') sourceUrl: string = '';
  /** 上游 `MainRouteSourceLogin.type`：书源 / RSS / HTTP 朗读 / 正在读的书 / 有声书。 */
  @Prop @Watch('onSourceUrlChanged') loginType: number = SourceLoginType.BookSource;
  /** 上游 `MainRouteSourceLogin.sourceKey`（RSS 的 url、TTS 的 id 字符串）。 */
  @Prop @Watch('onSourceUrlChanged') loginSourceKey: string = '';
  /** 上游 `MainRouteSourceLogin.bookUrl`：ReadingBook / AudioBook 分支兜底取书用。 */
  @Prop @Watch('onSourceUrlChanged') loginBookUrl: string = '';
  /** 弹层关闭：上游 onDismissRequest → SourceLoginIntent.Back。 */
  onClose: () => void = () => {};
  /** 按钮 action 是外部 URL 时交给 Index 打开通用 WebView（验证码页）。 */
  onOpenWeb: (url: string) => void = (_url: string) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};

  /** 容器推来的完整状态（唯一数据源）。 */
  @State private uiState: SourceLoginUiState = emptySourceLoginUiState();
  /** 主弹层 / 登录头 / 日志三个 bindSheet 的显隐（由 `uiState.activeSheet` 派生）。 */
  @State private mainSheetVisible: boolean = false;
  @State private headerSheetVisible: boolean = false;
  @State private logSheetVisible: boolean = false;
  /** startAction 的 MoreVert 菜单（上游 :118-137 三项）。 */
  @State private menuVisible: boolean = false;
  /** 当前读到的日志行（打开弹层时从 AppLog.getAll() 取一次，清除后置空）。 */
  @State private logLines: AppLogEntry[] = [];
  /** 点某条日志弹出的详情文本（上游 LogDetailSheet 的 showDetail；空串表示不显示）。 */
  @State private logDetail: string = '';
  /** 行内 span 排版结果：`uiState.rows` 变化时重算一次。 */
  @State private spanRows: SpanRow[] = [];

  private model: SourceLoginViewModel | undefined = undefined;
  /** 上一帧的 activeSheet.kind，用来判断是否需要重算 span 行。 */
  private lastRowsSignature: string = '';
  /**
   * 日志详情的对话框 id：上游 LogDetailSheet.kt:23-43 用 AppAlertDialog（**居中对话框**，
   * 不是底部半模态），ArkUI 的 bindSheet 只能做半模态，形态对不上，
   * 所以改用 openCustomDialog 承载一个 M3 AlertDialog 形态的 builder。
   */
  private logDetailDialogId: number = -1;
  /** openCustomDialog 的 builder 需要存成成员（@Builder 方法不能直接传给 SDK）。 */
  private logDetailBuilder: (() => void) | undefined = undefined;
  /**
   * 主动收起主弹层去显示登录头时置 true：此时主弹层的 onDisappear 不能回调 onClose()，
   * 否则 Index 会把 loginSourceUrl 清空、整个组件被卸载，登录头也跟着消失。
   */
  private suppressClose: boolean = false;
  private webController: webview.WebviewController = new webview.WebviewController();

  aboutToAppear(): void {
    this.startContainer();
  }

  aboutToDisappear(): void {
    this.model?.dispose();
    this.model = undefined;
  }

  /** 换源（同一弹层实例复用到另一个源）时重建容器。 */
  onSourceUrlChanged(): void {
    this.menuVisible = false;
    this.headerSheetVisible = false;
    this.logSheetVisible = false;
    this.logDetail = '';
    this.logLines = [];
    this.lastRowsSignature = '';
    this.startContainer();
  }

  /** 建容器、绑两个 sink、注入运行态书与章、发 Initialize。 */
  private async startContainer(): Promise<void> {
    const hostContext = this.getUIContext().getHostContext();
    if (hostContext === undefined) { return; }
    this.model?.dispose();
    const model = new SourceLoginViewModel();
    model.setContext(hostContext);
    // 上游 ReadingBook 分支读 `ReadBook.book` / `ReadBook.durChapterIndex` 两个单例；
    // 本地没有 ReadBook，书与章由 Index 在打开登录时按 bookUrl / 章节下标交给这里。
    if (this.loginBookUrl.length > 0) {
      const book: Book | undefined = await appContainer().book.getBookByUrl(hostContext, this.loginBookUrl);
      if (book !== undefined) {
        const chapters: BookChapter[] = appContainer().book.cachedChapters(book);
        const chapterIndex = book.chapterIndex ?? -1;
        const chapter: BookChapter | undefined =
          chapters.find((item: BookChapter): boolean => item.index === chapterIndex);
        model.setReadingBook(book, chapter);
      }
    }
    model.bindEffectSink((effect: SourceLoginEffect): void => { this.handleEffect(effect); });
    model.bindStateSink((state: SourceLoginUiState): void => { this.applyState(state); });
    this.model = model;
    this.dispatch(sourceLoginIntentInitialize(
      this.loginType, this.loginSourceKey, this.loginBookUrl));
  }

  private dispatch(intent: SourceLoginIntent): void {
    this.model?.onIntent(intent);
  }

  /** 状态到达：同步 span 行与三个弹层的显隐。 */
  private applyState(state: SourceLoginUiState): void {
    this.uiState = state;
    const signature = state.rows.map((row: LoginRowUi): string => `${row.key}:${row.kind}:${row.title}`
      + `:${row.layout.flexGrow}:${row.layout.basisPercent}:${row.layout.wrapBefore}`
      + `:${row.layout.justify}:${row.options.length}`).join('|');
    if (signature !== this.lastRowsSignature) {
      this.lastRowsSignature = signature;
      this.spanRows = SourceLoginSheet.layoutRows(state.rows);
    }
    // kind 的字面值来自契约工厂 `sourceLoginSheetForm/LoginHeader/Log`，
    // 是首字母大写的 'Form' / 'LoginHeader' / 'Log'（与上游 sealed class 名一致）。
    const kind = state.activeSheet === undefined ? '' : state.activeSheet.kind;
    if (kind === 'Form') {
      this.mainSheetVisible = true;
      this.headerSheetVisible = false;
      this.logSheetVisible = false;
    } else if (kind === 'LoginHeader') {
      this.suppressClose = true;
      this.mainSheetVisible = false;
      this.headerSheetVisible = true;
      this.logSheetVisible = false;
    } else if (kind === 'Log') {
      this.suppressClose = true;
      this.mainSheetVisible = false;
      this.headerSheetVisible = false;
      this.logLines = AppLog.getAll();
      this.logSheetVisible = true;
    } else if (!this.suppressClose) {
      this.mainSheetVisible = false;
    }
  }

  private handleEffect(effect: SourceLoginEffect): void {
    if (effect.kind === 'Finish') {
      this.mainSheetVisible = false;
      this.visible = false;
      this.onClose();
      return;
    }
    if (effect.kind === 'ShowMessage') {
      this.onUnavailableAction(effect.message);
      return;
    }
    if (effect.kind === 'OpenExternalUrl') {
      this.onOpenWeb(effect.url);
      return;
    }
    if (effect.kind === 'CopyText') {
      this.copyText(effect.text);
    }
  }

  private async copyText(text: string): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard().setData(
        pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text));
      this.onUnavailableAction('已复制');
    } catch (_error) {
      this.onUnavailableAction('复制失败');
    }
  }

  /** 取某个控件当前值（`uiState.values` 是唯一来源）。 */
  private rowValue(key: string): string {
    const value = this.uiState.values.get(key);
    return value === undefined ? '' : value;
  }

  /** 上游 :126-134 RoundDropdownMenu 三项。 */
  private menuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    items.push({ key: 'show_header', title: Strings.get('show_login_header') });
    items.push({ key: 'del_header', title: Strings.get('del_login_header') });
    items.push({ key: 'log', title: Strings.get('log') });
    return items;
  }

  // ---- 行内排版（上游 SourceLoginSheets.kt:145-170 + ExploreKindLayout.kt:28-91） ----

  /**
   * 逐字照搬上游 ExploreKindLayout.kt:28-91 的 calculateFlexRows（maxSpan=6）：
   * Text 行恒占满一行；有 basisPercent 的按比例取列数；只给 flexGrow 的占 3 列；都没有占 2 列。
   * 每行末尾把剩余列数均摊补齐，保证一行内各控件 layoutWeight 之和恒为 6。
   */
  private static layoutRows(rows: LoginRowUi[]): SpanRow[] {
    const maxSpan = 6;
    const result: SpanRow[] = [];
    let current: LoginRowUi[] = [];
    let currentSpans: number[] = [];
    let currentSpan = 0;
    const fillTail = (): void => {
      if (current.length === 0) { return; }
      const remain = maxSpan - currentSpan;
      if (remain <= 0) { return; }
      const allSame = currentSpans.every((span: number): boolean => span === currentSpans[0]);
      if (allSame && current.length > 1) {
        const addEach = Math.floor(remain / current.length);
        let extra = remain % current.length;
        for (let index = 0; index < currentSpans.length; index++) {
          let add = addEach;
          if (extra > 0) { extra -= 1; add += 1; }
          currentSpans[index] = currentSpans[index] + add;
        }
      } else {
        currentSpans[currentSpans.length - 1] = currentSpans[currentSpans.length - 1] + remain;
      }
      currentSpan += remain;
    };
    for (const row of rows) {
      let span = 2;
      if (row.kind === 'Button' || row.kind === 'Select' || row.kind === 'Toggle') {
        if (row.layout.wrapBefore || row.layout.basisPercent >= 1.0) {
          span = maxSpan;
        } else if (row.layout.basisPercent > 0) {
          span = Math.round(maxSpan * row.layout.basisPercent);
          span = Math.min(Math.max(span, 1), maxSpan);
        } else if (row.layout.flexGrow > 0) {
          span = 3;
        }
      } else {
        // 文本行（text / password）上游恒 basisPercent=1 + wrapBefore=true，独占一行。
        span = maxSpan;
      }
      const wrap = (row.layout.wrapBefore && current.length > 0) || (currentSpan + span > maxSpan);
      if (wrap) {
        fillTail();
        result.push(new SpanRow(current, currentSpans));
        current = [];
        currentSpans = [];
        currentSpan = 0;
      }
      current.push(row);
      currentSpans.push(span);
      currentSpan += span;
      if (currentSpan >= maxSpan) {
        result.push(new SpanRow(current, currentSpans));
        current = [];
        currentSpans = [];
        currentSpan = 0;
      }
    }
    if (current.length > 0) {
      fillTail();
      result.push(new SpanRow(current, currentSpans));
    }
    return result;
  }

  // ---- 控件 ----

  @Builder ControlView(row: LoginRowUi) {
    Column() {
      if (row.kind === 'Button') {
        // 上游 SourceLoginSheets.kt:223-242 把 button 交给 ExploreKindMultiTypeItem，
        // 后者（ExploreKindItem.kt:46-145）是 GlassCard 圆角 12 + surface 底 + 居中
        // labelMediumEmphasized + 右侧 KeyboardArrowRight——不是 Material Button 大胶囊。
        LoginKindItem({
          label: row.title,
          glyphName: 'arrowForward',
          alignEnd: row.layout.justify === 'right',
          itemEnabled: !this.uiState.loading,
          onItemClick: () => { this.dispatch(sourceLoginIntentRunAction(row.key, false)); }
        })
      } else if (row.kind === 'Select') {
        // 上游 SelectTypeItem：文字是「标题 当前值」，点击弹 RoundDropdownMenu 选项。
        // 尾部图标对齐上游 ExploreKindMultiTypeItem.kt:384-393 的 Icons.Default.UnfoldMore。
        LoginKindItem({
          label: row.title + ' ' + (this.rowValue(row.key).length > 0 ? this.rowValue(row.key) :
            (row.options.length > 0 ? row.options[0] : '')),
          glyphName: 'unfoldMore',
          alignEnd: row.layout.justify === 'right',
          itemEnabled: !this.uiState.loading,
          options: row.options,
          onItemClick: () => {},
          onOptionPick: (option: string) => {
            this.dispatch(sourceLoginIntentValueChanged(row.key, option));
            this.dispatch(sourceLoginIntentRunAction(row.key, false));
          }
        })
      } else if (row.kind === 'Toggle') {
        // 上游 ToggleTypeItem：文字是「char + 标题」（justifySelf === 'right' 时反过来），
        // 点击在 chars 之间循环并执行 action，右侧 Refresh 图标提示「可切换」。
        LoginKindItem({
          label: row.layout.justify === 'right' ? row.title + this.rowValue(row.key) :
            this.rowValue(row.key) + row.title,
          glyphName: 'profileRefresh',
          alignEnd: row.layout.justify === 'right',
          itemEnabled: !this.uiState.loading,
          onItemClick: () => { this.cycleToggle(row); }
        })
      } else {
        // 上游 LoginRowUi.Text → AppTextField(label=row.title, singleLine)，是 M3 filled 文本框：
        // label 在框内、聚焦时上浮到框上方。ArkUI 的 TextInput 没有 floating label 能力，
        // 这里把 label 放在输入框上方（等价于聚焦态的位置），顺序与上游一致。
        Text(row.title).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').margin({ bottom: 4 })
        TextInput({ text: this.rowValue(row.key) })
          .type(row.password ? InputType.Password : InputType.Normal)
          .placeholderColor(this.themeColorTextTertiary)
          .fontColor(this.themeColorTextPrimary)
          .backgroundColor(this.themeColorSurfaceTertiary)
          .borderRadius({ topLeft: 4, topRight: 4 })
          .border({ width: { bottom: 1 }, color: this.themeColorTextTertiary })
          .onChange((value: string) => {
            this.dispatch(sourceLoginIntentValueChanged(row.key, value));
          })
          // 上游 `modifier.onFocusChanged { if (hadFocus && !focus.isFocused) onCommit() }`：
          // 失焦即提交（执行该行 action）。ArkUI 用 onEditChange(false) 表达失焦。
          .onEditChange((isEditing: boolean) => {
            if (!isEditing) { this.dispatch(sourceLoginIntentValueCommitted(row.key)); }
          })
          // 上游 `KeyboardActions(onDone = { onCommit() })`。
          .onSubmit(() => { this.dispatch(sourceLoginIntentValueCommitted(row.key)); })
      }
    }.width('100%')
  }

  /**
   * 上游 ToggleTypeItem 的 internalOnClick：在 chars 里找当前值，切到下一个（越界回 0），
   * 写回后执行该行的 action。
   */
  private cycleToggle(row: LoginRowUi): void {
    const chars = row.options.length > 0 ? row.options : ['chars', 'is null'];
    const current = chars.indexOf(this.rowValue(row.key));
    const next = current < 0 ? 0 : (current + 1) % chars.length;
    this.dispatch(sourceLoginIntentValueChanged(row.key, chars[next]));
    this.dispatch(sourceLoginIntentRunAction(row.key, false));
  }

  /**
   * 一行表单项：照上游 SourceLoginSheets.kt:152-170 的 Row(fillMaxWidth, spacedBy 8) +
   * 每项 weight = span/maxSpan。span 由 layoutRows 算出（和恒为 6）。
   */
  @Builder FormRowView(row: SpanRow) {
    Row({ space: 8 }) {
      ForEach(row.items, (item: LoginRowUi, index: number) => {
        Column() {
          this.ControlView(item)
        }.layoutWeight(row.spans[index])
      }, (item: LoginRowUi): string => item.key)
    }.width('100%').alignItems(VerticalAlign.Top)
  }

  /**
   * 弹层自绘 header：上游 AppModalBottomSheet.kt:171-215 的 hasHeader 布局——
   * 标题 titleMediumEmphasized 居中、左右各留 56 给 action，左 startAction、右 endAction。
   */
  @Builder SheetHeader() {
    Stack() {
      Text(this.uiState.title.length > 0 ? this.uiState.title : Strings.get('login'))
        .fontSize(TITLE_MEDIUM)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .padding({ left: 56, right: 56 })
      // startAction：仅表单态有（上游 form sheet 的 MoreVert 菜单）。
      if (!this.uiState.loading && this.uiState.mode === SourceLoginMode.Form) {
        Row() {
          AppGlyph({ name: 'more', glyphSize: 22, tint: this.themeColorTextTertiary })
        }
        .width(40).height(40)
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: 0 })
        .accessibilityText(Strings.get('menu'))
        .onClick(() => { this.menuVisible = !this.menuVisible; })
      }
      // endAction：Check（上游 form :138-144 与 web :280-286 都是「确认」）。
      Row() {
        AppGlyph({ name: 'profileCheck', glyphSize: 22, tint: this.themeColorAccent })
      }
      .width(40).height(40)
      .borderRadius(20)
      .justifyContent(FlexAlign.Center)
      .position({ x: '100%', y: 0 })
      .markAnchor({ x: 40, y: 0 })
      .accessibilityText(Strings.get('ok'))
      .onClick(() => {
        if (this.uiState.loading) { return; }
        this.dispatch(sourceLoginIntentConfirm());
      })
    }
    .width('100%')
    .height(40)
    .padding({ bottom: 16 })
  }

  @Builder MenuPanelBuilder() {
    UiMenuPanel({
      items: this.menuItems(),
      panelWidth: 160,
      onSelect: (key: string) => {
        this.menuVisible = false;
        if (key === 'show_header') {
          this.dispatch(sourceLoginIntentShowLoginHeader());
        } else if (key === 'del_header') {
          this.dispatch(sourceLoginIntentDeleteLoginHeader());
        } else {
          this.dispatch(sourceLoginIntentShowLog());
        }
      }
    })
  }

  /** WebView 请求头：`WebHeader[]` 形态（`loadUrl(url, headers)` 的入参）。 */
  private webHeaders(): Array<webview.WebHeader> {
    const result: Array<webview.WebHeader> = [];
    this.uiState.headers.forEach((value: string, key: string) => {
      result.push({ headerKey: key, headerValue: value });
    });
    return result;
  }

  @Builder SheetContent() {
    Column() {
      // @Builder 调用是语句不是组件实例，通用属性必须挂在包裹它的 Stack 上。
      Stack() {
        this.SheetHeader()
      }
      .width('100%')
      .bindPopup(this.menuVisible, {
        builder: () => { this.MenuPanelBuilder(); },
        placement: Placement.Bottom,
        enableArrow: false,
        autoCancel: true,
        onStateChange: (event: PopupStateChangeParam) => {
          if (!event.isVisible) { this.menuVisible = false; }
        }
      })

      if (this.uiState.loading) {
        // 上游 :66-77：Box(fillMaxWidth, heightIn(min 160), Center) + CircularProgressIndicator。
        Column() {
          LoadingProgress().width(48).height(48).color(this.themeColorAccent)
        }
        .width('100%').height(160)
        .justifyContent(FlexAlign.Center)
      } else if (this.uiState.mode === SourceLoginMode.Web) {
        // 上游 :276-302 SourceLoginWebSheet：contentPaddingEnabled=false、高度下限 520。
        // WebView 手势要留给网页本身，所以这个 sheet 不让内容区随手势拖拽。
        Stack({ alignContent: Alignment.Top }) {
          Web({ src: this.uiState.webUrl ?? '', controller: this.webController })
            .javaScriptAccess(true)
            .domStorageAccess(true)
            // 上游 `mixedContentMode = MIXED_CONTENT_ALWAYS_ALLOW`。
            .mixedMode(MixedMode.All)
            // 上游 `useWideViewPort = true` / `loadWithOverviewMode = true` / `builtInZoomControls = true`。
            .zoomAccess(true)
            .width('100%').height(520)
            .onControllerAttached(() => {
              // 上游 `state.headers[AppConst.UA_NAME]?.let { userAgentString = it }`。
              const ua = this.uiState.headers.get('User-Agent') ?? this.uiState.headers.get('user-agent');
              if (ua !== undefined && ua.length > 0) {
                this.webController.setCustomUserAgent(ua);
              }
              // 上游 `loadUrl(state.webUrl, state.headers)`：入口页带请求头加载。
              const headers = this.webHeaders();
              const url = this.uiState.webUrl ?? '';
              if (url.length > 0 && headers.length > 0) {
                this.webController.loadUrl(url, headers);
              }
            })
            .onPageBegin((event) => {
              this.dispatch(sourceLoginIntentWebPageStarted(event.url));
            })
            .onPageEnd((event) => {
              this.dispatch(sourceLoginIntentWebPageFinished(event.url));
            })
            .onProgressChange((event) => {
              this.dispatch(sourceLoginIntentWebProgressChanged(event.newProgress));
            })
            // 上游 `shouldOverrideUrlLoading`：http(s) 放行，其余交外部打开。
            .onLoadIntercept((event) => {
              const url = event.data.getRequestUrl();
              if (/^https?:\/\//i.test(url)) { return false; }
              this.onOpenWeb(url);
              return true;
            })
            // 上游 `onReceivedSslError { handler?.proceed() }`。
            .onSslErrorEventReceive((event) => {
              event.handler.handleConfirm();
            })
          // 上游 `if (webProgress in 0..99) LinearProgressIndicator(progress = webProgress/100f,
          // fillMaxWidth, align TopCenter)`。
          if (this.uiState.webProgress >= 0 && this.uiState.webProgress <= 99) {
            Progress({ value: this.uiState.webProgress, total: 100, type: ProgressType.Linear })
              .width('100%').height(3).color(this.themeColorAccent)
          }
        }
        .width('100%').height(520)
      } else {
        // 上游 :145-190 SourceLoginFormSheet 内容：verticalScroll + bottom 24 + spacedBy 8，
        // 行内按 calculateFlexRows 的 span 分列（SourceLoginSheets.kt:147-170）。
        Scroll() {
          Column({ space: 8 }) {
            ForEach(this.spanRows, (row: SpanRow) => {
              this.FormRowView(row)
            }, (row: SpanRow): string => row.items.map((item: LoginRowUi): string => item.key).join('|'))
          }
          .width('100%')
          .padding({ bottom: 24 })
        }
        .width('100%')
        // 不给 Scroll 设百分比高度：sheet 是 FIT_CONTENT，百分比相对父容器会形成循环依赖，
        // 算出的高度小于内容 → 表单底部控件被裁掉。上游 AppModalBottomSheet.kt:145-168 的
        // 做法是 Column(verticalScroll) 不设高、由 sheet 的 heightIn(max=容器高*0.8) 兜底，
        // 内容超高时 sheet 自身封顶、内容区内部滚动。
        .scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    // 上游 AppModalBottomSheet.kt:159-164 contentPaddingEnabled 时 start/end/bottom 各 16。
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themePureBlack ? '#17181E' : this.themeColorSurfaceElevated)
  }

  /**
   * 上游 :88-101 登录头是独立的 MarkdownSheet(title=login_header「登录头」, content=header,
   * endAction=MediumTonalButton(ContentCopy))，与 form/web 弹层**同时**显示、各自独立关闭
   * （Host 里两个 AppModalBottomSheet 并列 show）。
   */
  @Builder LoginHeaderSheet() {
    Column() {
      // 上游 :94-100 endAction = MediumTonalButton(ContentCopy)：标题居中、右上角复制图标。
      Stack() {
        Text(Strings.get('login_header'))
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1).width('100%').textAlign(TextAlign.Center)
          .padding({ left: 56, right: 56 })
        Row() {
          AppGlyph({ name: 'profileContentPaste', glyphSize: 22, tint: this.themeColorAccent })
        }
        .width(40).height(40)
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .position({ x: '100%', y: 0 })
        .markAnchor({ x: 40, y: 0 })
        .accessibilityText(Strings.get('copy_text'))
        .onClick(() => {
          const content = this.uiState.activeSheet === undefined ? '' : this.uiState.activeSheet.content;
          this.copyText(content);
        })
      }
      .width('100%').height(40).margin({ bottom: 16 })
      if (this.headerText().length === 0) {
        // 上游把登录头存在 CacheManager（BaseSource.kt:137-140），由书源 JS 调
        // source.putLoginHeader 写入。本地 Stage 运行时不提供该桥接，登录头恒为空，
        // 直接留白会让人以为界面坏了，所以给一行说明（本地扩展，上游无此文案）。
        Text('暂无登录头')
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 24, bottom: 24 })
      } else {
        Scroll() {
          Column() {
            MarkdownIntro({ source: this.headerText(), textColor: this.themeColorTextPrimary })
            Row().height(16)
          }.width('100%')
        }
        .width('100%').constraintSize({ maxHeight: '60%' }).scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themePureBlack ? '#17181E' : this.themeColorSurfaceElevated)
  }

  private headerText(): string {
    const sheet: SourceLoginSheetState | undefined = this.uiState.activeSheet;
    return sheet === undefined ? '' : sheet.content;
  }

  /**
   * 日志弹层：对齐上游 ui/widget/components/log/AppLogSheet.kt:47-76。
   * 标题 log「日志」+ endAction MediumTonalButton(DeleteSweep, contentDescription=clear「清除」)；
   * 空态 EmptyMessage(message=no_logs「暂无日志」)；否则列表项 = 时间(labelMedium/outline) + 内容(bodyMedium/onSurface, maxLines 2)。
   */
  @Builder LogSheet() {
    Column() {
      Stack() {
        Text(Strings.get('log'))
          .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary)
          .maxLines(1).width('100%').textAlign(TextAlign.Center)
          .padding({ left: 56, right: 56 })
        Row() {
          // 上游 AppLogSheet.kt:52 的 endAction 用 `Icons.Default.DeleteSweep`。
          AppGlyph({ name: 'deleteSweep', glyphSize: 22, tint: this.themeColorAccent })
        }
        .width(40).height(40)
        .borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .position({ x: '100%', y: 0 })
        .markAnchor({ x: 40, y: 0 })
        .accessibilityText(Strings.get('clear'))
        .onClick(() => {
          AppLog.clear();
          this.logLines = [];
        })
      }
      .width('100%').height(40).margin({ bottom: 16 })
      if (this.logLines.length === 0) {
        // 上游 :62-63 EmptyMessage(fillMaxWidth, message=no_logs)。
        Text(Strings.get('no_logs'))
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').textAlign(TextAlign.Center)
          .padding({ top: 24, bottom: 24 })
      } else {
        List() {
          ForEach(this.logLines, (entry: AppLogEntry) => {
            ListItem() {
              this.LogItemView(entry)
            }
          }, (entry: AppLogEntry) => `${entry.timestamp}:${entry.message.length}`)
        }
        .width('100%')
        // 上游 LazyColumn contentPadding bottom 16。
        .contentEndOffset(16)
        .constraintSize({ maxHeight: '60%' })
        .scrollBar(BarState.Auto)
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themePureBlack ? '#17181E' : this.themeColorSurfaceElevated)
  }

  /** 单条日志：上游 AppLogSheet.kt:110-136 LogItem（Column padding 16，时间在上、内容在下）。 */
  @Builder LogItemView(entry: AppLogEntry) {
    Column() {
      // 上游 AppLogSheet.kt:121-127：时间行 labelMedium/outline、正文 bodyMedium/onSurface。
      Text(AppLog.formatTime(entry.timestamp))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .maxLines(1).width('100%')
      Text(entry.content())
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').margin({ top: 4 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .onClick(() => { this.openLogDetailDialog(entry.content()); })
  }

  /**
   * 日志详情：上游 LogDetailSheet.kt:23-43 是 **AppAlertDialog**（居中对话框），不是底部半模态：
   * `AppAlertDialog(show, onDismissRequest, title = "Log", content = { SelectionContainer {
   *   Column(heightIn(max = 400.dp).verticalScroll(...)) { AppText(content, bodySmall) } } },
   *   confirmText = stringResource(android.R.string.ok), onConfirm = onDismissRequest)`。
   * 用 openCustomDialog 承载，容器/标题/按钮重排成 M3 Dialog 形态。
   */
  @Builder LogDetailSheet() {
    Column() {
      // M3 AlertDialog 标题：headlineSmall 档，左对齐。
      Text('Log')
        .fontSize(HEADLINE_SMALL).fontColor(this.themeColorTextPrimary)
        .maxLines(1).width('100%').textAlign(TextAlign.Start)
      // M3 AlertDialog 的 text 区：textContentColor=onSurfaceVariant、正文 bodySmall、
      // 最高 400dp（LogDetailSheet.kt:29-37）。这里直接给 Text 限高而不是包 Scroll：
      // Column 内的 Scroll 没有确定高度，内容撑不起时高度塌成 0，正文会整段消失。
      Text(this.logDetail)
        .fontSize(BODY_SMALL).fontColor(this.themeColorTextSecondary)
        .width('100%').copyOption(CopyOptions.LocalDevice)
        .constraintSize({ maxHeight: 400 })
        .margin({ top: 16 })
      // 确认按钮：M3 AlertDialog 的 confirmButton = PrimaryButton（filled，文字 labelLarge）。
      Row() {
        Button(Strings.get('dialog_confirm'))
          .type(ButtonType.Normal)
          .height(40)
          .fontSize(LABEL_LARGE)
          .fontColor(this.themeColorOnPrimary)
          .backgroundColor(this.themeColorAccent)
          .borderRadius(20)
          .onClick(() => { this.closeLogDetailDialog(); })
      }
      .width('100%').justifyContent(FlexAlign.End).margin({ top: 24 })
    }
    // M3 AlertDialog：minWidth 280vp、padding 24、圆角 28、底色 surfaceContainer。
    .width(312)
    .padding(24)
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(28)
  }

  /** 打开日志详情对话框（居中，对齐上游 AppAlertDialog）。 */
  private openLogDetailDialog(line: string): void {
    this.logDetail = line;
    this.logDetailBuilder = (): void => { this.LogDetailSheet(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.logDetailBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.logDetailDialogId = -1; this.logDetail = ''; }
    }).then((dialogId: number) => {
      this.logDetailDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开日志详情对话框失败:', error);
    });
  }

  /** 关闭日志详情对话框；重复关闭是安全调用。 */
  private closeLogDetailDialog(): void {
    if (this.logDetailDialogId >= 0) {
      this.getUIContext().getPromptAction().closeCustomDialog(this.logDetailDialogId);
      this.logDetailDialogId = -1;
    }
    this.logDetail = '';
  }

  build() {
    // ArkUI 一个组件只能绑定一个半模态：同一组件上后挂的会覆盖前一个、两个都弹不出来
    // （编辑页曾因同一写法导致点字段/帮助全无反应）。所以两个弹层各挂一个兄弟 Stack。
    // 注意：兄弟的声明顺序**不**决定层级（上机实测：调整顺序后截图 sha256 与调整前完全相同），
    // 两个 bindSheet 无法像上游那样叠加显示。上游 SourceLoginSheets.kt:88-101 是 form 弹层与
    // 登录头 MarkdownSheet 并列 show、视觉叠加；本地改成「打开登录头时收起主弹层、关掉后恢复」，
    // 形态不同但用户能看到登录头内容，不会出现被主弹层压住只剩一条标题的情况。
    Column() {
      // 主弹层（form / web / loading 三态）。
      // 上游 MainNavGraph.kt:390-408 登录是模态覆盖层；本地用 bindSheet 承载同一条壳。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet($$this.mainSheetVisible, this.SheetContent(), {
        height: this.uiState.mode === SourceLoginMode.Web && !this.uiState.loading
          ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
        dragBar: true,
        // 上游 SourceLoginSheets.kt 三个弹层都走 AppModalBottomSheet，其 M3 分支
        // （AppModalBottomSheet.kt:145-153）只画 DragHandle、无右上关闭按钮。
        showClose: false,
        // 同登录头：上游点 scrim 关闭，本地必须保持 enableOutsideInteractive 默认 false。
        enableOutsideInteractive: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.mainSheetVisible = false;
          if (this.suppressClose) {
            // 正在切到登录头/日志弹层：不清源、不通知关闭。
            this.suppressClose = false;
            return;
          }
          // 上游 form/web 弹层的 onDismissRequest 是 `Back`（`finish(saveDraft = true)`）。
          this.dispatch(sourceLoginIntentBack());
        }
      })
      // 登录头弹层：与主弹层互斥显示（两个 bindSheet 无法叠加，见 build() 开头注释）。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet($$this.headerSheetVisible, this.LoginHeaderSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        // 上游 MarkdownSheet（AboutSheets.kt:33-60）没有右上关闭按钮。
        showClose: false,
        // 上游 M3 ModalBottomSheet 点 scrim 走 onDismissRequest 关闭。ArkUI 的
        // enableOutsideInteractive=true 是「允许与弹层外部交互」= 点击穿透到下层、
        // 弹层不关（实测点遮罩截图 sha256 不变）；要「点遮罩关闭」必须保持默认 false。
        enableOutsideInteractive: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        // 上游 SourceLoginViewModel.kt:99-102 DismissSheet：关掉登录头后
        // activeSheet 回到 Form（form 模式）或 null（web 模式）。
        onDisappear: () => {
          this.headerSheetVisible = false;
          this.suppressClose = false;
          this.dispatch(sourceLoginIntentDismissSheet());
        }
      })
      // 日志弹层（上游 :102-105 AppLogSheet）：同样与主弹层互斥，关掉后回主弹层。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet($$this.logSheetVisible, this.LogSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        // 上游 AppLogSheet 走 AppModalBottomSheet，M3 分支无右上关闭按钮。
        showClose: false,
        enableOutsideInteractive: false,
        backgroundColor: this.themeColorSurfaceTertiary,
        onDisappear: () => {
          this.logSheetVisible = false;
          this.suppressClose = false;
          this.dispatch(sourceLoginIntentDismissSheet());
        }
      })
      // 日志详情不再是半模态：上游 LogDetailSheet.kt:23 是 AppAlertDialog（居中对话框），
      // 已改由 openCustomDialog 承载（见 openLogDetailDialog）。
    }
    .width(0).height(0)
  }
}
