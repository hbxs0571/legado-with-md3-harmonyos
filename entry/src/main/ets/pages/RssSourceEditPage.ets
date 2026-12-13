// 订阅源（RSS 源）编辑页（批5 容器化）。对齐上游
// `ui/rss/source/edit/RssSourceEditScreen.kt`（104 行）+ `RssSourceEditRoute.kt`（62 行）：
// 页面只画 UI 与发 Intent，业务状态（草稿 JSON、四 tab 字段表、六个开关、dirty、sheet、对话框）
// 全在 `viewmodel/RssSourceEditViewModel.ets` 里，效果由 handleEffect 回放到宿主回调。
//
// 与书源编辑页（`BookSourceEditPage.ets`）的四处结构差异，全部来自上游：
// 1. 页签行用 `AppTabRow`（上游 `:69-74` 直接用它），书源页是 `Tabs` + 自绘 tabCard；
// 2. 页面切换用 `HorizontalPager`（上游 `:78`）→ 本地 `Swiper`，与页签双向同步；
// 3. 内容纵向间距 `spacedBy(10.dp)`（上游 `:78`），书源页是 12；
// 4. 选项区两行三格里的「类型」「布局」两格是下拉菜单（上游 `:101` 的 RoundDropdownMenu），
//    书源页只有一个类型下拉。
//
// 三处平台适配（均为「上游有、平台没有」）：
// - `Icons.Default.BugReport` / `MoreVert` / `Save` → `AppGlyph` 的 `'bugReport'` / `'more'` / `'profileSave'`；
// - 读剪贴板必须走 `PasteButton` 授权（上游 `context.getClipText()` 无此限制）；
// - `stringArrayResource(R.array.rss_type / layout_type)` 本地资源表里没有对应数组，改成模块级常量
//   `RSS_TYPES` / `ARTICLE_STYLES`，取值照 `values-zh-rCN/arrays.xml` 原文。

import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { sharePlainText } from '../lib/SystemShare';
import { AppTopBar, TopBarBackButton, TopBarButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { AppTabRow } from '../components/AppTabRow';
import { AppFab } from '../components/booksource/AppFab';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppLogSheet } from '../components/AppLogSheet';
import { MarkdownIntro } from '../components/MarkdownIntro';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { BODY_LARGE, BODY_LARGE_LINE_HEIGHT, BODY_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import {
  BookSourceEditFieldUi
} from '../domain/contract/BookSourceEditContract';
import {
  RSS_SOURCE_EDIT_TABS,
  RssSourceEditEffect,
  RssSourceEditIntent,
  RssSourceEditUiState,
  emptyRssSourceEditUiState,
  rssSourceEditIntentBack,
  rssSourceEditIntentClearCookie,
  rssSourceEditIntentCopy,
  rssSourceEditIntentDiscardChanges,
  rssSourceEditIntentDismissDialog,
  rssSourceEditIntentDismissSheet,
  rssSourceEditIntentEditField,
  rssSourceEditIntentHelp,
  rssSourceEditIntentImport,
  rssSourceEditIntentLoad,
  rssSourceEditIntentPaste,
  rssSourceEditIntentSave,
  rssSourceEditIntentSaveDebug,
  rssSourceEditIntentSaveLogin,
  rssSourceEditIntentSaveVariable,
  rssSourceEditIntentSelectTab,
  rssSourceEditIntentSetArticleStyle,
  rssSourceEditIntentSetCookieJar,
  rssSourceEditIntentSetEnabled,
  rssSourceEditIntentSetPreload,
  rssSourceEditIntentSetSingleUrl,
  rssSourceEditIntentSetType,
  rssSourceEditIntentSetVariable,
  rssSourceEditIntentShare,
  rssSourceEditIntentShowLog,
  rssSourceEditIntentToggleAutoComplete,
  rssSourceEditIntentUpdateField,
  rssSourceEditIntentUpdateVariable,
  rssSourceEditTabTitle
} from '../domain/contract/RssSourceEditContract';
import { RssSourceEditViewModel } from '../viewmodel/RssSourceEditViewModel';
import { Strings } from '../lib/Strings';

/**
 * 源类型三档，照抄上游 `values-zh-rCN/arrays.xml` 的 `rss_type`。
 *
 * 为什么是常量而不是资源：本地 `resources/base/element/string.json` 只有单个 `layout_type`
 * 字符串（`:5736`），没有 `rss_type` / `layout_type` 两个数组，`stringArrayResource` 无等价物。
 */
const RSS_TYPES: string[] = ['网页', '图片', '视频'];

/** 文章布局五档，照抄上游 `values-zh-rCN/arrays.xml` 的 `layout_type`。 */
const ARTICLE_STYLES: string[] = ['列表', '单列', '双列', '瀑布', '三列'];

/**
 * 选项格文案。上游 `RssSourceEditScreen.kt:101-102` 里三格取资源、两格是 `"类型：X"` 形式的
 * 硬编码字面量（上游本身就硬编码，不是本地漏抽资源）。
 *
 * 为什么是函数不是模块级常量：`Strings.get` 依赖 `setAppContext`，模块级常量在 import 期
 * 求值，那一刻 `EntryApplication.onCreate` 还没执行，`Strings.get` 会抛「AppContext 尚未初始化」
 * ——真机表现为启动即崩（书源编辑页同款处理）。
 */
function optionTitles(): Record<string, string> {
  return {
    'enabled': Strings.get('is_enable'),
    'singleUrl': Strings.get('single_url'),
    'cookieJar': Strings.get('auto_save_cookie'),
    'preload': Strings.get('enable_preload')
  };
}

/**
 * 溢出菜单九项，顺序照抄上游 `:104 RssEditMenu`：
 * login / auto_complete / copy_source / paste_source / set_source_variable / str_share /
 * cookie（对应 ClearCookie）/ log / help。
 *
 * 直接用 `UiMenuItem`（而不是另立同形 interface）：ArkTS 不支持结构类型互传。
 * 标题同样必须是函数——理由同 `optionTitles`。
 */
function moreMenuItems(): UiMenuItem[] {
  return [
    { key: 'login', title: Strings.get('login') },
    { key: 'autocomplete', title: Strings.get('auto_complete') },
    { key: 'copy', title: Strings.get('copy_source') },
    { key: 'paste', title: Strings.get('paste_source') },
    { key: 'variables', title: Strings.get('set_source_variable') },
    { key: 'share', title: Strings.get('str_share') },
    { key: 'cookie', title: Strings.get('cookie') },
    { key: 'log', title: Strings.get('log') },
    { key: 'help', title: Strings.get('help') }
  ];
}

@Component
export struct RssSourceEditPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 进入时携带的源 URL；空串表示新建（上游 `MainRouteRssSourceEdit()` 无参）。 */
  @Prop @Watch('onSourceUrlChanged') editingSourceUrl: string = '';
  /**
   * 宿主转发的系统返回键请求：宿主 `handleSystemBack` 无法直接调页面方法，用 +1 的 revision
   * 通知（全仓 reader 菜单/图片预览同款模式）。页面收到即派发 Back，由容器判断 dirty
   * 决定弹「退出」确认还是直接 Finish。
   */
  @Prop @Watch('onBackRequestChanged') backRequestRevision: number = 0;
  /** 上游 `RssSourceEditRoute.kt:21` 的 `onBack(savedSourceUrl)`：空串表示未保存。 */
  onBack: (savedSourceUrl: string) => void = (_savedSourceUrl: string) => {};
  onLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  onDebug: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  onMessage: (message: string) => void = (_message: string) => {};

  /** 容器 UiState（每次 mutate 整体替换，ArkUI @State 只跟踪一层）。 */
  @State private uiState: RssSourceEditUiState = emptyRssSourceEditUiState();
  /**
   * 容器状态里「分支判别值 + 内嵌文本」的投影。
   *
   * ArkTS 不对 `this.uiState.activeSheet.editor` 这类成员访问做类型收窄，@Builder 里没法
   * 先判 undefined 再用；所以把 sheet 分支和它携带的文本在 stateSink 里投影成扁平字段。
   * 它们全部由容器推送，页面不写。
   */
  @State private activeSheetKind: string = '';
  @State private helpText: string = '';
  @State private variableTitle: string = '';
  @State private variableValue: string = '';
  @State private variableComment: string = '';
  @State private confirmDiscardVisible: boolean = false;

  /** 纯界面态：溢出菜单 / 类型下拉 / 布局下拉的展开。 */
  @State private moreMenuVisible: boolean = false;
  @State private typeMenuVisible: boolean = false;
  @State private styleMenuVisible: boolean = false;
  /** 顶栏随内容滚动折叠（上游 `GlassTopAppBarDefaults.defaultScrollBehavior()`）。 */
  @State private collapsedHeader: boolean = false;
  /**
   * 连续折叠进度 0..1，等价 M3 `TopAppBarState.collapsedFraction = heightOffset / heightOffsetLimit`。
   * 上游 heightOffsetLimit 由下行（展开标题区）实测高度决定，本地下行高度是固定的
   * 「展开高 - 收起高」，所以分母直接用这个差值。
   */
  @State private headerCollapseFraction: number = 0;

  /** 容器实例。 */
  private model: RssSourceEditViewModel | undefined = undefined;
  /** HorizontalPager 的本地对应物：Swiper 的控制器，页签点击与滑动都改它的 index。 */
  private pagerController: SwiperController = new SwiperController();
  /**
   * 剪贴板读取授权对话框：HarmonyOS 读剪贴板必须由 `PasteButton` 触发一次用户授权
   * （`pasteboard.getSystemPasteboard().getData()` 直接调用在 API 12+ 会拿不到内容），
   * 上游 `context.getClipText()` 无此限制，属于平台适配层差异。
   */
  private pasteAuthDialogId: number = -1;
  private pasteAuthDialogBuilder: (() => void) | undefined = undefined;
  /** 四个 tab 各自独立的 Scroller，供顶栏折叠判定读取 yOffset。 */
  private tabScrollers: Scroller[] = [
    new Scroller(), new Scroller(), new Scroller(), new Scroller()
  ];

  aboutToAppear(): void {
    this.bindModel();
  }

  aboutToDisappear(): void {
    this.closePasteAuthDialog();
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private onSourceUrlChanged(): void {
    this.dispatch(rssSourceEditIntentLoad(this.editingSourceUrl));
  }

  /** 宿主按下返回键：交给容器判定 dirty（上游 `RssSourceEditScreen.kt:49 BackHandler`）。 */
  private onBackRequestChanged(): void {
    this.dispatch(rssSourceEditIntentBack());
  }

  /** 建容器、接两个 sink、灌 context，然后发 Load（上游 `Route.kt:27-28` 同序）。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new RssSourceEditViewModel();
    this.model = model;
    model.bindStateSink((state: RssSourceEditUiState): void => { this.applyUiState(state); });
    model.bindEffectSink((effect: RssSourceEditEffect): void => { this.handleEffect(effect); });
    model.initialize(this.getUIContext().getHostContext());
    this.dispatch(rssSourceEditIntentLoad(this.editingSourceUrl));
  }

  /** stateSink：整体替换 UiState，并投影出 sheet 分支与内嵌文本。 */
  private applyUiState(state: RssSourceEditUiState): void {
    this.uiState = state;
    const sheet = state.activeSheet;
    this.activeSheetKind = sheet === undefined ? '' : sheet.kind;
    if (sheet !== undefined && sheet.kind === 'Help') {
      this.helpText = sheet.content;
    }
    if (sheet !== undefined && sheet.kind === 'Variable' && sheet.editor !== undefined) {
      this.variableTitle = sheet.editor.title;
      this.variableValue = sheet.editor.value;
      this.variableComment = sheet.editor.comment;
    }
    const dialog = state.activeDialog;
    this.confirmDiscardVisible = dialog !== undefined && dialog.kind === 'ConfirmDiscard';
  }

  private dispatch(intent: RssSourceEditIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** effectSink：对齐上游 `RssSourceEditRoute.kt:29-45` 的 collectLatest 八支。 */
  private handleEffect(effect: RssSourceEditEffect): void {
    if (effect.kind === 'Finish') {
      this.onBack(effect.textValue);
    } else if (effect.kind === 'Debug') {
      this.onDebug(effect.textValue);
    } else if (effect.kind === 'Login') {
      this.onLogin(effect.textValue);
    } else if (effect.kind === 'Copy') {
      this.copyToClipboard(effect.textValue);
    } else if (effect.kind === 'Share') {
      this.shareText(effect.textValue);
    } else if (effect.kind === 'ReadClipboard') {
      this.openPasteAuthDialog();
    } else if (effect.kind === 'Message') {
      this.onMessage(effect.textValue);
    }
    // `Variable` 上游是 `is Variable -> Unit`（容器内部已就地打开变量 sheet）。
  }

  /** 上游 `Context.sendToClip(text)`：写剪贴板 + toast `copy_complete`（已拷贝）。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text));
      this.onMessage(Strings.get('copy_complete'));
    } catch (error) {
      console.warn('写入剪贴板失败:', error);
      this.onMessage(Strings.get('copy_complete'));
    }
  }

  /** 上游 `Context.share(text)`：ACTION_SEND + chooser，本地走 Share Kit。 */
  private shareText(text: string): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    if (context === undefined) {
      this.onMessage(Strings.get('can_not_share'));
      return;
    }
    sharePlainText(context, text, Strings.get('share')).then((shown: boolean): void => {
      if (!shown) {
        this.onMessage(Strings.get('can_not_share'));
      }
    });
  }

  /** 打开剪贴板读取授权对话框（唯一合规的读取路径，见字段注释）。 */
  private openPasteAuthDialog(): void {
    if (this.pasteAuthDialogId >= 0) {
      return;
    }
    this.pasteAuthDialogBuilder = (): void => { this.PasteAuthContent(); };
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: this.pasteAuthDialogBuilder,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      onWillDismiss: () => { this.pasteAuthDialogId = -1; }
    }).then((dialogId: number) => {
      this.pasteAuthDialogId = dialogId;
    }).catch((error: Error) => {
      console.warn('打开剪贴板授权对话框失败:', error);
    });
  }

  private closePasteAuthDialog(): void {
    if (this.pasteAuthDialogId >= 0) {
      try {
        this.getUIContext().getPromptAction().closeCustomDialog(this.pasteAuthDialogId);
      } catch (error) {
        console.warn('关闭剪贴板授权对话框失败:', error);
      }
      this.pasteAuthDialogId = -1;
    }
  }

  /**
   * 授权通过后读剪贴板并把文本交给容器 `Import(text)`（上游 `Route.kt:36-40`）。
   *
   * 不能用 `getPrimaryText()`：剪贴板里没有 text/plain 记录时它返回 undefined，
   * 必须按记录条数取第 0 条再 `toPlainText()`（先例 BookSourceEditPage.ets:326-352）。
   */
  private async pasteFromClipboard(result: PasteButtonOnClickResult): Promise<void> {
    this.closePasteAuthDialog();
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onMessage(Strings.get('clipboard_empty'));
      return;
    }
    let text: string = '';
    try {
      const data = await pasteboard.getSystemPasteboard().getData();
      const count: number = data.getRecordCount();
      if (count === 0) {
        this.onMessage(Strings.get('clipboard_empty'));
        return;
      }
      text = data.getRecord(0).toPlainText();
    } catch (error) {
      console.warn('读取剪贴板失败:', error);
      this.onMessage(Strings.get('clipboard_empty'));
      return;
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      // 上游 Route 里这句是硬编码字面量 `context.toastOnUi("剪贴板为空")`。
      this.onMessage(Strings.get('clipboard_empty'));
      return;
    }
    this.dispatch(rssSourceEditIntentImport(text));
  }

  /** 某个 tab 的字段表：容器按 `RSS_SOURCE_EDIT_TABS` 建好，页面只取。 */
  private fieldsOf(tab: string): BookSourceEditFieldUi[] {
    const fields: BookSourceEditFieldUi[] | undefined = this.uiState.fields.get(tab);
    return fields === undefined ? [] : fields;
  }

  /** 当前 tab 在 `RSS_SOURCE_EDIT_TABS` 里的下标（Swiper 与页签行都要数字）。 */
  private selectedTabIndex(): number {
    const index: number = RSS_SOURCE_EDIT_TABS.indexOf(this.uiState.selectedTab);
    return index < 0 ? 0 : index;
  }

  /** 四个 tab 的中文标题（`rssSourceEditTabTitle` 是契约里的映射，避免每次重建数组）。 */
  private tabTitles(): string[] {
    const titles: string[] = [];
    for (const tab of RSS_SOURCE_EDIT_TABS) {
      titles.push(rssSourceEditTabTitle(tab));
    }
    return titles;
  }

  /**
   * 正在编辑的字段 path：容器态（上游 `state.selectedField`，`Screen.kt:82` 从 UiState 读）。
   * 返回空串表示未打开字段 sheet。
   */
  private editingFieldPath(): string {
    const path: string | undefined = this.uiState.selectedField;
    return path === undefined ? '' : path;
  }

  /**
   * 正在编辑的字段：上游是在**全部 tab** 的字段里按 path 找
   * （`state.fields.values.flatten().firstOrNull { it.path == state.selectedField }`），
   * 因为字段可能属于另一个 tab（例如改完 tab 再关闭 sheet）。
   */
  private editingField(): BookSourceEditFieldUi | undefined {
    const path: string = this.editingFieldPath();
    if (path.length === 0) {
      return undefined;
    }
    for (const tab of RSS_SOURCE_EDIT_TABS) {
      const fields: BookSourceEditFieldUi[] = this.fieldsOf(tab);
      for (let i = 0; i < fields.length; i++) {
        if (fields[i].path === path) {
          return fields[i];
        }
      }
    }
    return undefined;
  }

  private editingFieldLabel(): string {
    const field = this.editingField();
    return field === undefined ? '' : field.label;
  }

  private editingFieldValue(): string {
    const field = this.editingField();
    return field === undefined ? '' : field.value;
  }

  /**
   * 顶栏折叠：按滚动偏移算连续进度，对齐 M3 `collapsedFraction = heightOffset / heightOffsetLimit`。
   * 上游由 nestedScroll 直接驱动 heightOffset，这里拿 ArkUI 的 Scroll 偏移折算：
   * 滚过下行（展开标题区）的全部高度即视为完全收起。不挂 animateTo —— 上游随手指连续变化。
   */
  private updateHeaderOffset(scroller: Scroller): void {
    const offset = scroller.currentOffset().yOffset;
    const limit = TOP_BAR_EXPANDED_HEIGHT - TOP_BAR_COLLAPSED_HEIGHT;
    const next = limit > 0 ? Math.min(1, Math.max(0, offset / limit)) : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerCollapseFraction) > 0.001) {
      this.headerCollapseFraction = next;
    }
    const shouldCollapse = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 溢出菜单动作 → Intent（上游 `:104` 九项，每项先收菜单再派发）。 */
  private onMoreAction(key: string): void {
    this.moreMenuVisible = false;
    if (key === 'login') {
      this.dispatch(rssSourceEditIntentSaveLogin());
    } else if (key === 'autocomplete') {
      this.dispatch(rssSourceEditIntentToggleAutoComplete());
    } else if (key === 'copy') {
      this.dispatch(rssSourceEditIntentCopy());
    } else if (key === 'paste') {
      this.dispatch(rssSourceEditIntentPaste());
    } else if (key === 'variables') {
      this.dispatch(rssSourceEditIntentSetVariable());
    } else if (key === 'share') {
      this.dispatch(rssSourceEditIntentShare());
    } else if (key === 'cookie') {
      this.dispatch(rssSourceEditIntentClearCookie());
    } else if (key === 'log') {
      this.dispatch(rssSourceEditIntentShowLog());
    } else if (key === 'help') {
      this.dispatch(rssSourceEditIntentHelp());
    }
  }

  /** 类型下拉菜单项：三档，选中项打勾。 */
  private typeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let i = 0; i < RSS_TYPES.length; i++) {
      items.push({ key: String(i), title: RSS_TYPES[i], selected: this.uiState.type === i });
    }
    return items;
  }

  /** 布局下拉菜单项：五档，选中项打勾。 */
  private styleMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    for (let i = 0; i < ARTICLE_STYLES.length; i++) {
      items.push({ key: String(i), title: ARTICLE_STYLES[i], selected: this.uiState.articleStyle === i });
    }
    return items;
  }

  /** 溢出菜单当前项（「自动补全」带勾选态，上游 `isSelected = autoComplete`）。 */
  private currentMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = moreMenuItems();
    for (let i = 0; i < items.length; i++) {
      if (items[i].key === 'autocomplete') {
        items[i].selected = this.uiState.autoComplete;
      }
    }
    return items;
  }

  // ── 顶栏槽位 ──────────────────────────────────────────────────────────────

  @Builder
  editNavSlot() {
    // 上游 `:67 navigationIcon = TopBarNavigationButton(onClick = onBack)`：
    // 这里的 onBack 是容器 Back（dirty 时弹确认框），不是宿主直接退出。
    TopBarBackButton({ onSelect: () => { this.dispatch(rssSourceEditIntentBack()); } })
  }

  @Builder
  editActionsSlot() {
    // 上游 `:68` 顺序：BugReport（保存并调试）在前、MoreVert（更多）在后。
    TopBarButton({
      icon: 'bugReport', showDivider: false, accessibilityLabel: Strings.get('debug_source'),
      onSelect: () => { this.dispatch(rssSourceEditIntentSaveDebug()); }
    })
    // 「更多」是下拉菜单不是底部弹层：上游用 RoundDropdownMenu。
    Stack() {
      TopBarButton({
        icon: 'more', showDivider: false, accessibilityLabel: Strings.get('more_menu'),
        onSelect: () => { this.moreMenuVisible = true; }
      })
    }
    .bindPopup(this.moreMenuVisible, {
      builder: () => { this.MoreMenuPanel(); },
      placement: Placement.Bottom,
      enableArrow: false,
      autoCancel: true,
      onStateChange: (event: PopupStateChangeParam) => {
        if (!event.isVisible) { this.moreMenuVisible = false; }
      }
    })
  }

  // ── 内容 ────────────────────────────────────────────────────────────────

  /**
   * 字段卡片：对齐上游 `SourceEditFieldCard`（书源编辑页同一个组件，RSS 复用）——
   * label 用 titleSmall/Bold、值摘要用 bodyMedium/onSurfaceVariant、空值「—」、maxLines4 省略；
   * 点击整卡发 `EditField(path)` 打开底部 sheet。
   */
  @Builder
  FieldCard(field: BookSourceEditFieldUi) {
    Column() {
      // 上游 titleSmall = 14.sp Bold（Typography.kt:30），调用点须显式加 Bold。
      Text(field.label).fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold)
        .fontColor(this.themeColorTextPrimary).width('100%')
      Text(field.value.length > 0 ? field.value : '—')
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
        .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%').margin({ top: 4 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    // 上游 SourceEditFieldCard 用 GlassCard 壳：containerColor 默认 surfaceContainer
    // （= themeColorSurfaceTertiary），cornerRadius 默认 baseCardCornerRadius=16f。
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius(16)
    .onClick(() => { this.dispatch(rssSourceEditIntentEditField(field.path)); })
  }

  /**
   * 选项卡片：对齐上游 `SourceEditOptionCard`（BookSourceEditScreen.kt:321-370）——
   * GlassCard 壳 + labelSmall(11sp) 单行标题 + 选中时 16dp Check。
   *
   * 取值一律走 `optionTitle` / `optionChecked` 方法而不是 @Builder 传参：ArkUI 的 @Builder
   * 按值传参不建立响应式依赖，传进来的拷贝变了不会重绘（书源页实测切类型、开关都不刷新）。
   */
  @Builder
  OptionCard(kind: string, onClick: () => void) {
    Row() {
      Text(this.optionTitle(kind))
        .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
        // 上游 `.basicMarquee()`：单行超长时跑马灯滚动，本地对应 TextOverflow.MARQUEE。
        .maxLines(1).textOverflow({ overflow: TextOverflow.MARQUEE })
        .layoutWeight(1).padding({ top: 8, bottom: 8 })
      if (this.optionChecked(kind)) {
        // 上游 AppIcon(Check, size 16, padding end 8, tint = primary)。
        AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
          .margin({ left: 4, right: 8 })
      }
    }
    .width('100%')
    .padding({ left: 12, right: 4 })
    .justifyContent(FlexAlign.SpaceBetween).alignItems(VerticalAlign.Center)
    .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
    .onClick(onClick)
  }

  /**
   * 选项格标题。上游 `Screen.kt:101` 的「类型」「布局」两格把当前取值拼进标题
   * （`"类型：${types.getOrNull(s.type).orEmpty()}"`），另外四格取资源。
   */
  private optionTitle(kind: string): string {
    if (kind === 'type') {
      return `类型：${this.currentTypeName()}`;
    }
    if (kind === 'style') {
      return `布局：${this.currentStyleName()}`;
    }
    return optionTitles()[kind];
  }

  private optionChecked(kind: string): boolean {
    if (kind === 'enabled') {
      return this.uiState.enabled;
    }
    if (kind === 'singleUrl') {
      return this.uiState.singleUrl;
    }
    if (kind === 'cookieJar') {
      return this.uiState.cookieJar;
    }
    if (kind === 'preload') {
      return this.uiState.preload;
    }
    return false;
  }

  /** 上游 `types.getOrNull(s.type).orEmpty()`：越界给空串，不崩。 */
  private currentTypeName(): string {
    const name: string | undefined = RSS_TYPES[this.uiState.type];
    return name === undefined ? '' : name;
  }

  private currentStyleName(): string {
    const name: string | undefined = ARTICLE_STYLES[this.uiState.articleStyle];
    return name === undefined ? '' : name;
  }

  /**
   * 选项区：对齐上游 `RssEditOptions`（`Screen.kt:100-103`）两行三列网格。
   * 第一行 = 类型下拉 / 布局下拉 / 启用；第二行 = 单URL / 自动保存 Cookie / 预加载。
   */
  @Builder
  OptionsGrid() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.End }) {
          this.OptionCard('type', () => { this.typeMenuVisible = true; })
        }.layoutWeight(1)
        // @Builder 调用返回 void，不能链式挂属性；bindPopup 挂在外层 Stack 上。
        .bindPopup(this.typeMenuVisible, {
          builder: () => { this.TypeMenuBuilder(); },
          placement: Placement.Bottom,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (event: PopupStateChangeParam) => {
            if (!event.isVisible) { this.typeMenuVisible = false; }
          }
        })
        Stack({ alignContent: Alignment.End }) {
          this.OptionCard('style', () => { this.styleMenuVisible = true; })
        }.layoutWeight(1)
        .bindPopup(this.styleMenuVisible, {
          builder: () => { this.StyleMenuBuilder(); },
          placement: Placement.Bottom,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (event: PopupStateChangeParam) => {
            if (!event.isVisible) { this.styleMenuVisible = false; }
          }
        })
        Stack() {
          this.OptionCard('enabled',
            () => { this.dispatch(rssSourceEditIntentSetEnabled(!this.uiState.enabled)); })
        }.layoutWeight(1)
      }.width('100%')
      Row({ space: 8 }) {
        Stack() {
          this.OptionCard('singleUrl',
            () => { this.dispatch(rssSourceEditIntentSetSingleUrl(!this.uiState.singleUrl)); })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('cookieJar',
            () => { this.dispatch(rssSourceEditIntentSetCookieJar(!this.uiState.cookieJar)); })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('preload',
            () => { this.dispatch(rssSourceEditIntentSetPreload(!this.uiState.preload)); })
        }.layoutWeight(1)
      }.width('100%')
    }.width('100%')
  }

  @Builder
  TypeMenuBuilder() {
    UiMenuPanel({
      items: this.typeMenuItems(),
      panelWidth: 160,
      onSelect: (key: string) => {
        this.typeMenuVisible = false;
        this.dispatch(rssSourceEditIntentSetType(Number(key)));
      }
    })
  }

  @Builder
  StyleMenuBuilder() {
    UiMenuPanel({
      items: this.styleMenuItems(),
      panelWidth: 160,
      onSelect: (key: string) => {
        this.styleMenuVisible = false;
        this.dispatch(rssSourceEditIntentSetArticleStyle(Number(key)));
      }
    })
  }

  @Builder
  MoreMenuPanel() {
    UiMenuPanel({
      items: this.currentMenuItems(),
      panelWidth: 220,
      onSelect: (key: string) => { this.onMoreAction(key); }
    })
  }

  // ── sheet 与对话框 ────────────────────────────────────────────────────────

  /**
   * 字段编辑 sheet：对齐上游 `SourceEditFieldSheet`（BookSourceEditScreen.kt:220-252）——
   * 单一输入框（minLines4/maxLines24），按字段 label 作标题，实时回写、无确认/取消按钮。
   * onChange 直接发 UpdateField（上游 onValueChange 实时回写），关闭即完成。
   */
  @Builder
  FieldSheetBuilder() {
    Column() {
      Text(this.editingFieldLabel()).fontSize(TITLE_LARGE).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 20, right: 20, top: 16, bottom: 8 })
      TextArea({ placeholder: this.editingFieldLabel(), text: this.editingFieldValue() })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .constraintSize({ minHeight: 96, maxHeight: 320 })
        .margin({ left: 20, right: 20, bottom: 20 })
        .onChange((value: string) => {
          this.dispatch(rssSourceEditIntentUpdateField(this.editingFieldPath(), value));
        })
    }
    .width('100%').backgroundColor(this.themeColorSurfacePrimary)
  }

  /**
   * 源变量编辑面板：对齐上游 `VariableEditorSheet`（标题 + 右上保存 + variable 输入框 + 变量说明）。
   * 值的读写走容器 `CacheManager.getVariable/putVariable`，不写进订阅源 JSON 的 variable 键。
   */
  @Builder
  VariableSheetBuilder() {
    Column() {
      Row() {
        Text(this.variableTitle).fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
          .fontColor(this.themeColorTextPrimary).layoutWeight(1)
        Row() {
          AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
        }
        .width(40).height(40).borderRadius(20)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(Strings.get('save'))
        .onClick(() => { this.dispatch(rssSourceEditIntentSaveVariable()); })
      }.width('100%').padding({ bottom: 12 })
      Text('variable').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ bottom: 6 })
      TextArea({ text: this.variableValue, placeholder: '' })
        .width('100%').constraintSize({ minHeight: 96, maxHeight: 200 })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .onChange((value: string) => { this.dispatch(rssSourceEditIntentUpdateVariable(value)); })
      Text(Strings.get('variable_comment')).fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextSecondary).width('100%')
        .padding({ top: 16, bottom: 6 })
      Scroll() {
        Text(this.variableComment).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
          .width('100%').textAlign(TextAlign.Start)
          .copyOption(CopyOptions.LocalDevice)
      }.width('100%').constraintSize({ maxHeight: 200 })
    }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })
  }

  /**
   * 帮助弹层：对齐上游 `:87-91 MarkdownSheet(title = R.string.help, content = helpSheet.content)`。
   */
  @Builder
  HelpSheetBuilder() {
    Column() {
      Text(Strings.get('help'))
        .fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor(this.themeColorTextPrimary)
        .width('100%').textAlign(TextAlign.Center)
        .padding({ left: 56, right: 56, bottom: 16 })
      Scroll() {
        Column() {
          MarkdownIntro({
            source: this.helpText,
            textColor: this.themeColorTextPrimary,
            bodySize: BODY_LARGE,
            bodyLineHeight: BODY_LARGE_LINE_HEIGHT
          })
          Row().height(16)
        }.width('100%')
      }
      .width('100%').constraintSize({ maxHeight: '80%' })
      .scrollBar(BarState.Off)
      .align(Alignment.TopStart)
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor(this.themeColorSurfaceTertiary)
    .borderRadius({ topLeft: 28, topRight: 28 })
  }

  /**
   * 日志弹层内容：复用公共组件 `AppLogSheet`（标题 + 清空 + 空态 + 列表 + 详情浮层），
   * 与书架页、书源编辑页、阅读页同一个组件（上游也是公共 AppLogSheet）。
   */
  @Builder
  LogSheetBuilder() {
    AppLogSheet({
      show: true,
      onDismissRequest: () => { this.dispatch(rssSourceEditIntentDismissSheet()); }
    })
  }

  /** 剪贴板读取授权对话框内容（`PasteButton` 是唯一能拿到授权的入口）。 */
  @Builder
  PasteAuthContent() {
    Column({ space: 16 }) {
      Text(Strings.get('paste_auth_required'))
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
      Row({ space: 12 }) {
        Button(Strings.get('cancel'))
          .type(ButtonType.Normal)
          .width(120).height(40).borderRadius(20)
          .backgroundColor(Color.Transparent)
          .border({ width: 1.5, color: this.themeColorAccent })
          .fontColor(this.themeColorAccent).fontSize(LABEL_LARGE)
          .onClick(() => { this.closePasteAuthDialog(); })
        PasteButton({ text: PasteDescription.PASTE, buttonType: ButtonType.Capsule })
          .width(120).height(40)
          .onClick(async (_event: ClickEvent, result: PasteButtonOnClickResult) => {
            await this.pasteFromClipboard(result);
          })
      }.width('100%')
    }
    .width(312).padding(24)
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(28)
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          // 上游 `:67` 标题恒为 rss_source_edit「编辑订阅源」，不区分新建。
          title: Strings.get('rss_source_edit'),
          hasNavigation: true,
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerCollapseFraction,
          navigationIcon: () => { this.editNavSlot() },
          actions: () => { this.editActionsSlot() }
        })

        // 上游 `:69-74`：页签行在顶栏 Column 内、紧贴标题栏下方，宽度填满。
        AppTabRow({
          titles: this.tabTitles(),
          selectedIndex: this.selectedTabIndex(),
          onSelect: (index: number) => {
            const tab: string | undefined = RSS_SOURCE_EDIT_TABS[index];
            if (tab !== undefined) {
              this.dispatch(rssSourceEditIntentSelectTab(tab));
            }
          }
        })

        Stack({ alignContent: Alignment.BottomEnd }) {
          // 上游 `:78 HorizontalPager(pager, fillMaxSize())`：四页横向滑动，与页签双向同步。
          Swiper(this.pagerController) {
            ForEach(RSS_SOURCE_EDIT_TABS, (tab: string, index: number) => {
              Scroll(this.tabScrollers[index]) {
                // 上游 `spacedBy(10.dp)`。
                Column({ space: 10 }) {
                  if (index === 0) {
                    this.OptionsGrid()
                  }
                  ForEach(this.fieldsOf(tab), (field: BookSourceEditFieldUi) => {
                    this.FieldCard(field)
                  },
                  // key 带上值：ArkUI 的 ForEach 只重建 key 变化的项，
                  // 只用 path 作 key 时字段值改了卡片不会刷新。
                  (field: BookSourceEditFieldUi) => `${field.path}#${field.value}`)
                }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 96 })
              }.width('100%').height('100%').scrollBar(BarState.Off)
                .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
                .onScroll(() => { this.updateHeaderOffset(this.tabScrollers[index]); })
            }, (tab: string) => tab)
          }
          .index(this.selectedTabIndex())
          .loop(false)
          .indicator(false)
          .cachedCount(1)
          .width('100%').height('100%')
          .onChange((index: number) => {
            const tab: string | undefined = RSS_SOURCE_EDIT_TABS[index];
            if (tab !== undefined && tab !== this.uiState.selectedTab) {
              this.dispatch(rssSourceEditIntentSelectTab(tab));
            }
          })

          // 右下保存 FAB：上游 `:77 AppFloatingActionButton(onIntent(Save), tooltipText = action_save)`。
          AppFab({
            icon: 'profileSave',
            fabAccessibilityText: Strings.get('action_save'),
            onFabClick: () => { this.dispatch(rssSourceEditIntentSave()); }
          })
          .margin({ right: 16, bottom: 16 })

          // 变量 sheet 的承载点：ArkUI 一个组件只能绑一个半模态，故各自占一个 1×1 占位节点。
          Stack() {
          }
          .width(1).height(1)
          .bindSheet(this.activeSheetKind === 'Variable', this.VariableSheetBuilder(), {
            backgroundColor: this.themeColorSurfaceTertiary,
            height: SheetSize.FIT_CONTENT,
            showClose: false,
            // 上游 AppModalBottomSheet 点遮罩即 onDismissRequest；enableOutsideInteractive=true
            // 会把点击透传给底层页面且不关闭，与上游不一致，故一律用默认 false。
            onDisappear: () => { this.dispatch(rssSourceEditIntentDismissSheet()); }
          })
        }
        .layoutWeight(1)
        // 帮助 sheet 挂内层 Stack（上游 MarkdownSheet 走 AppModalBottomSheet）。
        .bindSheet(this.activeSheetKind === 'Help', this.HelpSheetBuilder(), {
          backgroundColor: this.themeColorSurfaceTertiary,
          height: SheetSize.FIT_CONTENT,
          // 上游 AppModalBottomSheet 的 M3 分支只画 DragHandle、无右上关闭按钮。
          showClose: false,
          onDisappear: () => { this.dispatch(rssSourceEditIntentDismissSheet()); }
        })
      }
      .width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : this.themeColorSurfacePrimary)
      // 字段 sheet 挂最外层 Column。上游 SourceEditFieldSheet 同样去掉了「取消/确认」按钮，
      // 因此必须保留遮罩可点，否则 sheet 打开后无关闭途径。
      .bindSheet(this.editingFieldPath().length > 0, this.FieldSheetBuilder(), {
        backgroundColor: this.themeColorSurfaceTertiary,
        height: SheetSize.FIT_CONTENT,
        showClose: false,
        onDisappear: () => { this.dispatch(rssSourceEditIntentEditField(undefined)); }
      })

      // 日志 sheet：上游 AppLogSheet 内部就是 AppModalBottomSheet（标题 + 清空按钮 + 列表），
      // 本地公共组件只画内容，所以外面必须用 bindSheet 补齐半模态外壳与遮罩。
      Stack() {
      }
      .width(1).height(1)
      .bindSheet(this.activeSheetKind === 'Log', this.LogSheetBuilder(), {
        backgroundColor: this.themeColorSurfaceTertiary,
        height: SheetSize.FIT_CONTENT,
        showClose: false,
        onDisappear: () => { this.dispatch(rssSourceEditIntentDismissSheet()); }
      })

      // 未保存退出确认：上游 `Route.kt:52-61 AppAlertDialog(show = activeDialog == ConfirmDiscard)`，
      // 确认「是」= DismissDialog（留在页面），「否」= DiscardChanges（放弃并退出）。
      if (this.confirmDiscardVisible) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width('100%').height('100%')
            .backgroundColor('#52000000')
            .onClick(() => { this.dispatch(rssSourceEditIntentDismissDialog()); })
            .accessibilityLevel('no')
          AppAlertDialog({
            title: Strings.get('exit'),
            text: Strings.get('exit_no_save'),
            confirmText: Strings.get('yes'),
            dismissText: Strings.get('no'),
            onConfirm: () => { this.dispatch(rssSourceEditIntentDismissDialog()); },
            onDismiss: () => { this.dispatch(rssSourceEditIntentDiscardChanges()); }
          })
        }.width('100%').height('100%')
      }
    }
    .width('100%').height('100%')
  }
}
