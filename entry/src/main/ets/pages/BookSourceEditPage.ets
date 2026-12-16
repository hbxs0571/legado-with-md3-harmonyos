// 书源编辑页（P5 / 批9-A 容器化）。对齐上游 BookSourceEditRoute.kt + BookSourceEditScreen.kt：
// 页面只画 UI 与发 Intent，业务状态（草稿 JSON、字段表、六个开关、dirty、sheet、对话框）
// 全在 `viewmodel/BookSourceEditViewModel.ets` 里，效果由 handleEffect 回放到宿主回调。
// 本文件只剩三类状态：容器 UiState 的镜像、纯界面态（菜单展开、字段 sheet 的 path、顶栏折叠）。

import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { BookSource } from '../model/BookSource';
import { BookSourceCodec } from '../data/codec/BookSourceCodec';
import { encodeSourceScope } from '../bookSource/SearchScopeCodec';
import { sharePlainText } from '../lib/SystemShare';
import { AppTopBar, TopBarBackButton, TopBarButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT } from '../components/TopBar';
import { AppGlyph } from '../components/AppGlyph';
import { AppFab } from '../components/booksource/AppFab';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppLogSheet } from '../components/AppLogSheet';
import { MarkdownIntro } from '../components/MarkdownIntro';
import { UiMenuPanel, UiMenuItem } from '../components/UiMenu';
import { BODY_LARGE, BODY_LARGE_LINE_HEIGHT, BODY_MEDIUM, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import {
  BOOK_SOURCE_EDIT_TABS,
  BookSourceEditEffect,
  BookSourceEditFieldUi,
  BookSourceEditIntent,
  BookSourceEditUiState,
  bookSourceEditIntentClearCookie,
  bookSourceEditIntentCopy,
  bookSourceEditIntentDiscardChanges,
  bookSourceEditIntentDismissDialog,
  bookSourceEditIntentDismissSheet,
  bookSourceEditIntentImportText,
  bookSourceEditIntentLoad,
  bookSourceEditIntentPaste,
  bookSourceEditIntentRequestBack,
  bookSourceEditIntentSave,
  bookSourceEditIntentSaveAndDebug,
  bookSourceEditIntentSaveAndLogin,
  bookSourceEditIntentSaveAndSearch,
  bookSourceEditIntentSaveAndSetVariable,
  bookSourceEditIntentSaveVariable,
  bookSourceEditIntentSelectTab,
  bookSourceEditIntentSetCookieJarEnabled,
  bookSourceEditIntentSetCustomButton,
  bookSourceEditIntentSetEnabled,
  bookSourceEditIntentSetEventListener,
  bookSourceEditIntentSetExploreEnabled,
  bookSourceEditIntentSetSourceType,
  bookSourceEditIntentShare,
  bookSourceEditIntentShowHelp,
  bookSourceEditIntentShowLog,
  bookSourceEditIntentToggleAutoComplete,
  bookSourceEditIntentUpdateField,
  bookSourceEditIntentUpdateVariable,
  bookSourceEditTabTitle,
  emptyBookSourceEditUiState
} from '../domain/contract/BookSourceEditContract';
import { BookSourceEditViewModel } from '../viewmodel/BookSourceEditViewModel';
import { Strings } from '../lib/Strings';

/** 类型下拉四档，对齐上游 R.array.book_type（values-zh-rCN/arrays.xml:3-8：文本/音频/图片/文件）。 */
function sourceTypes(): string[] {
  return [
    Strings.get('book_type_text'),
    Strings.get('book_type_audio'),
    Strings.get('book_type_image'),
    Strings.get('book_type_file')
  ];
}

/**
 * 选项格标题：上游 BookSourceEditScreen.kt:254-319 的六格文案（类型格另取 SOURCE_TYPES）。
 *
 * 为什么是函数不是模块级常量：`customButton` 那格要取资源，而模块级常量在 import 期
 * 求值，那一刻 `setAppContext` 还没执行（`EntryAbility.onCreate` 才调），`Strings.get`
 * 会抛「AppContext 尚未初始化」——真机表现为启动即崩。上游这里是 Composable 里的
 * `stringResource` 调用，取用时才解析，改成函数与上游时序一致。
 */
function optionTitles(): Record<string, string> {
  return {
    'sourceType': '',
    'enabled': Strings.get('is_enable'),
    'explore': Strings.get('discovery'),
    'cookieJar': Strings.get('auto_save_cookie'),
    'eventListener': Strings.get('is_event_listener'),
    'customButton': Strings.get('custom_button')
  };
}

// 十项顺序与文案照上游 BookSourceEditScreen.kt:383-413 的 RoundDropdownMenuItem：
// login 登录 / search 搜索 / cookie 清除 Cookie / auto_complete 自动补全（带勾）/
// copy_source 拷贝源 / paste_source 粘贴源 / set_source_variable 设置源变量 /
// str_share 字符串分享 / log 日志 / help 帮助。
// 直接用 UiMenuItem（而不是另立同形 interface）：ArkTS 不支持结构类型互传。
function moreItems(): UiMenuItem[] {
  return [
    { key: 'login', title: Strings.get('login') },
    { key: 'search', title: Strings.get('search') },
    { key: 'clear_cookie', title: Strings.get('cookie') },
    { key: 'autocomplete', title: Strings.get('auto_complete') },
    { key: 'copy', title: Strings.get('copy_source') },
    { key: 'paste', title: Strings.get('paste_source') },
    { key: 'variables', title: Strings.get('set_source_variable') },
    { key: 'share', title: Strings.get('str_share') },
    { key: 'log', title: Strings.get('log') },
    { key: 'help', title: Strings.get('help') }
  ];
}

@Entry
@Component
export struct BookSourceEditPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';

  /** 进入时携带的书源；undefined 表示新建。只用来取 sourceUrl 交给容器 load。 */
  @Prop @Watch('onSourceChanged') editingSource?: BookSource = undefined;
  /**
   * 宿主转发的系统返回键请求：宿主 `handleSystemBack` 无法直接调页面方法，
   * 用 +1 的 revision 通知（全仓 reader 菜单/图片预览同款模式）。页面收到即派发 RequestBack，
   * 由容器判断 dirty 决定弹「退出」确认还是直接 Finish。
   */
  @Prop @Watch('onBackRequestChanged') backRequestRevision: number = 0;
  onBack: () => void = () => {};
  /** 搜索：宿主收 scope 串（上游 Route 是 `onSearch(SearchScope(source))`）。 */
  onOpenSearchScope: (scopeRaw: string) => void = (_scopeRaw: string) => {};
  onUnavailableAction: (message: string) => void = (_message: string) => {};
  /** P9 登录/清 Cookie/源变量回调，由 Index 接线。 */
  onOpenSourceLogin: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  onClearSourceCookie: (sourceUrl: string) => void = (_sourceUrl: string) => {};
  /** 打开书源调试页（P10，顶栏「调试源」）。 */
  onOpenSourceDebug: (sourceUrl: string) => void = (_sourceUrl: string) => {};

  /** 容器 UiState（每次 mutate 整体替换，ArkUI @State 只跟踪一层）。 */
  @State private uiState: BookSourceEditUiState = emptyBookSourceEditUiState();
  /**
   * 容器状态里几个「分支判别值 + 内嵌文本」的投影。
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

  /** 纯界面态：溢出菜单 / 类型下拉的展开。 */
  @State private moreMenuVisible: boolean = false;
  @State private sourceTypeMenuVisible: boolean = false;
  /**
   * 字段编辑 sheet 的当前 path：**页面本地态**，对齐上游 `remember { mutableStateOf<String?>(null) }`
   * （BookSourceEditScreen.kt:73）。字段值从 uiState.fieldGroups 现取，不另存草稿副本。
   */
  @State private editingFieldPath: string = '';
  /** 顶栏随内容滚动折叠。上游是随滚动连续插值（collapsedFraction），本地同向实现。 */
  @State private collapsedHeader: boolean = false;
  /**
   * 连续折叠进度 0..1，等价 M3 `TopAppBarState.collapsedFraction = heightOffset / heightOffsetLimit`。
   * 上游 heightOffsetLimit 由下行（展开标题区）实测高度决定（AppBar.kt:2927-2933），
   * 本地下行高度是固定的「展开高 - 收起高」，所以分母直接用这个差值。
   */
  @State private headerCollapseFraction: number = 0;

  /** 容器实例。 */
  private model: BookSourceEditViewModel | undefined = undefined;
  /**
   * 剪贴板读取授权对话框：HarmonyOS 读剪贴板必须由 `PasteButton` 触发一次用户授权
   * （`pasteboard.getSystemPasteboard().getData()` 直接调用在 API 12+ 会拿不到内容），
   * 上游 `context.getClipText()` 无此限制，属于平台适配层差异。
   */
  private pasteAuthDialogId: number = -1;
  private pasteAuthDialogBuilder: (() => void) | undefined = undefined;
  /** 六个 tab 各自独立的 Scroller，供顶栏折叠判定读取 yOffset。 */
  private tabScrollers: Scroller[] = [
    new Scroller(), new Scroller(), new Scroller(), new Scroller(), new Scroller(), new Scroller()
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

  private onSourceChanged(): void {
    this.dispatch(bookSourceEditIntentLoad(this.editingSource?.bookSourceUrl));
  }

  /** 宿主按下返回键：交给容器判定 dirty（上游 `RequestBack`）。 */
  private onBackRequestChanged(): void {
    this.dispatch(bookSourceEditIntentRequestBack());
  }

  /** 建容器、接两个 sink、灌 context，然后发 Load。 */
  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    const model = new BookSourceEditViewModel();
    this.model = model;
    model.bindStateSink((state: BookSourceEditUiState): void => { this.applyUiState(state); });
    model.bindEffectSink((effect: BookSourceEditEffect): void => { this.handleEffect(effect); });
    model.initialize(this.getUIContext().getHostContext());
    this.dispatch(bookSourceEditIntentLoad(this.editingSource?.bookSourceUrl));
  }

  /** stateSink：整体替换 UiState，并投影出 sheet 分支与内嵌文本。 */
  private applyUiState(state: BookSourceEditUiState): void {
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

  private dispatch(intent: BookSourceEditIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /**
   * effectSink：对齐上游 BookSourceEditRoute.kt:38-70 的 collectLatest 分支。
   *
   * `OpenSearch` 上游是把整条书源 JSON 反序列化后 `SearchScope(source)`
   * （= `encodeSourceScope(name, url)`），本地同样在这里转成 scope 串再交宿主。
   */
  private handleEffect(effect: BookSourceEditEffect): void {
    if (effect.kind === 'Finish') {
      this.onBack();
    } else if (effect.kind === 'OpenDebug') {
      this.onOpenSourceDebug(effect.textValue);
    } else if (effect.kind === 'OpenLogin') {
      this.onOpenSourceLogin(effect.textValue);
    } else if (effect.kind === 'OpenSearch') {
      const source: BookSource | null = BookSourceCodec.parse(effect.textValue);
      if (source === null) {
        this.onUnavailableAction('书源内容不合法，无法搜索');
        return;
      }
      this.onOpenSearchScope(encodeSourceScope(source.bookSourceName, source.bookSourceUrl));
    } else if (effect.kind === 'CopyText') {
      this.copyToClipboard(effect.textValue);
    } else if (effect.kind === 'ShareText') {
      this.shareText(effect.textValue);
    } else if (effect.kind === 'ReadClipboard') {
      this.openPasteAuthDialog();
    } else if (effect.kind === 'ShowMessage') {
      this.onUnavailableAction(effect.textValue);
    }
    // OpenVariable 上游是 `is OpenVariable -> Unit`（容器内部已就地打开变量 sheet）。
  }

  /** 上游 `Context.sendToClip(text)`：写剪贴板 + toast `copy_complete`（已拷贝）。 */
  private async copyToClipboard(text: string): Promise<void> {
    try {
      await pasteboard.getSystemPasteboard()
        .setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text));
      this.onUnavailableAction(Strings.get('copy_complete'));
    } catch (error) {
      console.warn('写入剪贴板失败:', error);
      this.onUnavailableAction('复制失败');
    }
  }

  /** 上游 `Context.share(text, title)`：ACTION_SEND + chooser，本地走 Share Kit。 */
  private shareText(text: string): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    if (context === undefined) {
      this.onUnavailableAction(Strings.get('can_not_share'));
      return;
    }
    sharePlainText(context, text, Strings.get('share')).then((shown: boolean): void => {
      if (!shown) {
        this.onUnavailableAction(Strings.get('can_not_share'));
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
   * 授权通过后读剪贴板并把文本交给容器 `ImportText`。
   *
   * 不能用 `getPrimaryText()`：剪贴板里没有 text/plain 记录时它返回 undefined，
   * 必须按记录条数取第 0 条再 `toPlainText()`（先例 OtherSettingsPage.ets:456-475）。
   */
  private async pasteFromClipboard(result: PasteButtonOnClickResult): Promise<void> {
    this.closePasteAuthDialog();
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onUnavailableAction('未获得读取剪贴板授权');
      return;
    }
    let text: string = '';
    try {
      const data = await pasteboard.getSystemPasteboard().getData();
      const count: number = data.getRecordCount();
      if (count === 0) {
        this.onUnavailableAction('剪贴板为空');
        return;
      }
      text = data.getRecord(0).toPlainText();
    } catch (error) {
      console.warn('读取剪贴板失败:', error);
      this.onUnavailableAction('剪贴板为空');
      return;
    }
    if (text === undefined || text === null || text.trim().length === 0) {
      // 上游 Route 里这句是硬编码字面量 `context.toastOnUi("剪贴板为空")`。
      this.onUnavailableAction('剪贴板为空');
      return;
    }
    this.dispatch(bookSourceEditIntentImportText(text));
  }

  /** 当前 tab 的字段表：容器按 `BOOK_SOURCE_EDIT_TABS` 建好，页面只取。 */
  private currentFields(): BookSourceEditFieldUi[] {
    const fields: BookSourceEditFieldUi[] | undefined = this.uiState.fieldGroups.get(this.uiState.selectedTab);
    return fields === undefined ? [] : fields;
  }

  /** 当前 tab 在 `BOOK_SOURCE_EDIT_TABS` 里的下标（Tabs 的 index 要数字）。 */
  private selectedTabIndex(): number {
    const index: number = BOOK_SOURCE_EDIT_TABS.indexOf(this.uiState.selectedTab);
    return index < 0 ? 0 : index;
  }

  /** 正在编辑的字段：path 是页面态，值从容器字段表现取（同上游 :75）。 */
  private editingField(): BookSourceEditFieldUi | undefined {
    if (this.editingFieldPath.length === 0) {
      return undefined;
    }
    const fields: BookSourceEditFieldUi[] = this.currentFields();
    for (let i = 0; i < fields.length; i++) {
      if (fields[i].path === this.editingFieldPath) {
        return fields[i];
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

  /** 溢出菜单的动作列表；「自动补全」带当前勾选态（上游 isSelected = state.autoComplete）。 */
  private moreMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const templates = moreItems();
    for (let i = 0; i < templates.length; i++) {
      const item = templates[i];
      items.push({
        key: item.key,
        title: item.title,
        selected: item.key === 'autocomplete' ? this.uiState.autoComplete : false
      });
    }
    return items;
  }

  /**
   * 溢出菜单动作 → Intent。上游 BookSourceEditMenu（:374-418）每项先收起菜单再派发，
   * 顺序与 intent 一一对应。
   */
  private onMoreAction(key: string): void {
    this.moreMenuVisible = false;
    if (key === 'login') {
      this.dispatch(bookSourceEditIntentSaveAndLogin());
    } else if (key === 'search') {
      this.dispatch(bookSourceEditIntentSaveAndSearch());
    } else if (key === 'clear_cookie') {
      this.dispatch(bookSourceEditIntentClearCookie());
    } else if (key === 'autocomplete') {
      this.dispatch(bookSourceEditIntentToggleAutoComplete());
    } else if (key === 'copy') {
      this.dispatch(bookSourceEditIntentCopy());
    } else if (key === 'paste') {
      this.dispatch(bookSourceEditIntentPaste());
    } else if (key === 'variables') {
      this.dispatch(bookSourceEditIntentSaveAndSetVariable());
    } else if (key === 'share') {
      this.dispatch(bookSourceEditIntentShare());
    } else if (key === 'log') {
      this.dispatch(bookSourceEditIntentShowLog());
    } else if (key === 'help') {
      this.dispatch(bookSourceEditIntentShowHelp());
    }
  }

  /** 类型下拉菜单项：对齐上游 RoundDropdownMenu 的四档，选中项打勾。 */
  private sourceTypeMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    const types = sourceTypes();
    for (let i = 0; i < types.length; i++) {
      items.push({ key: String(i), title: types[i], selected: this.uiState.bookSourceType === i });
    }
    return items;
  }

  /**
   * 字段卡片：对齐上游 SourceEditFieldCard（BookSourceEditScreen.kt:193-218）。
   * label 用 titleSmall，值摘要用 bodyMedium/onSurfaceVariant、空值「—」、maxLines4 省略；
   * 点击整卡打开底部 sheet 编辑。
   */
  @Builder FieldCard(field: BookSourceEditFieldUi) {
    Column() {
      // 上游 titleSmall = 14.sp Bold（Typography.kt:30），调用点须显式加 Bold。
      Text(field.label).fontSize(TITLE_SMALL).fontWeight(FontWeight.Bold).fontColor(this.themeColorTextPrimary).width('100%')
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
    .onClick(() => { this.editingFieldPath = field.path; })
  }

  /**
   * 选项卡片：对齐上游 SourceEditOptionCard（BookSourceEditScreen.kt:321-370）——
   * GlassCard 壳 + labelSmall(11sp) 单行标题 + 可选 subtitle TextCard + 选中时 16dp Check。
   */
  @Builder OptionCard(kind: string, onClick: () => void) {
    Row() {
      Text(this.optionTitle(kind))
        .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
        // 上游 .basicMarquee()：单行超长时跑马灯滚动，本地对应 TextOverflow.MARQUEE。
        .maxLines(1).textOverflow({ overflow: TextOverflow.MARQUEE })
        .layoutWeight(1).padding({ top: 8, bottom: 8 })
      if (this.optionSubtitle(kind).length > 0) {
        // 上游 TextCard(backgroundColor = colorScheme.surface, cornerRadius = 16.dp)。
        Text(this.optionSubtitle(kind))
          .fontSize(LABEL_SMALL).fontColor(this.themeColorTextSecondary)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .borderRadius(16).backgroundColor(this.themeColorSurfacePrimary)
      }
      if (this.optionChecked(kind)) {
        // 上游 AppIcon(Check, size 16, padding end 8, tint = primary)。
        AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
          .margin({ left: 4, right: 8 })
      }
    }
    .width('100%')
    .padding({ left: 12, right: 4 })
    .justifyContent(FlexAlign.SpaceBetween).alignItems(VerticalAlign.Center)
    // 上游同样用 GlassCard 壳：surfaceContainer + baseCardCornerRadius(16f)。
    .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(16)
    .onClick(onClick)
  }

  /**
   * 选项格取值一律走方法而不是 @Builder 传参。
   *
   * ArkUI 的 @Builder 按值传参不建立响应式依赖：`OptionCard(title, subtitle, checked, ...)`
   * 里读的是传进来的那份拷贝，uiState 变了不会重绘（实测切类型、开关都不刷新）。
   * 改成在 Builder 内部读 this.uiState，状态依赖才成立。
   */
  private optionTitle(kind: string): string {
    if (kind === 'sourceType') {
      return sourceTypes()[this.uiState.bookSourceType];
    }
    return optionTitles()[kind];
  }

  private optionSubtitle(kind: string): string {
    // 上游类型格把当前类型名同时当副标题（BookSourceEditScreen.kt:262）。
    return kind === 'sourceType' ? sourceTypes()[this.uiState.bookSourceType] : '';
  }

  private optionChecked(kind: string): boolean {
    if (kind === 'enabled') {
      return this.uiState.enabled;
    }
    if (kind === 'explore') {
      return this.uiState.enabledExplore;
    }
    if (kind === 'cookieJar') {
      return this.uiState.enabledCookieJar;
    }
    if (kind === 'eventListener') {
      return this.uiState.eventListener;
    }
    if (kind === 'customButton') {
      return this.uiState.customButton;
    }
    return false;
  }

  /** 选项区：对齐上游 BookSourceOptions（BookSourceEditScreen.kt:254-319）两行三列网格。 */
  @Builder OptionsGrid() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Stack({ alignContent: Alignment.End }) {
          this.OptionCard('sourceType', () => { this.sourceTypeMenuVisible = true; })
        }.layoutWeight(1)
        // @Builder 调用返回 void，不能链式挂属性；bindPopup 挂在外层 Stack 上。
        .bindPopup(this.sourceTypeMenuVisible, {
          builder: () => { this.TypeMenuBuilder(); },
          placement: Placement.Bottom,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (event: PopupStateChangeParam) => {
            if (!event.isVisible) { this.sourceTypeMenuVisible = false; }
          }
        })
        Stack() {
          this.OptionCard('enabled', () => { this.dispatch(bookSourceEditIntentSetEnabled(!this.uiState.enabled)); })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('explore',
            () => { this.dispatch(bookSourceEditIntentSetExploreEnabled(!this.uiState.enabledExplore)); })
        }.layoutWeight(1)
      }.width('100%')
      Row({ space: 8 }) {
        Stack() {
          this.OptionCard('cookieJar',
            () => { this.dispatch(bookSourceEditIntentSetCookieJarEnabled(!this.uiState.enabledCookieJar)); })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('eventListener',
            () => { this.dispatch(bookSourceEditIntentSetEventListener(!this.uiState.eventListener)); })
        }.layoutWeight(1)
        Stack() {
          this.OptionCard('customButton',
            () => { this.dispatch(bookSourceEditIntentSetCustomButton(!this.uiState.customButton)); })
        }.layoutWeight(1)
      }.width('100%')
    }.width('100%')
  }

  @Builder TypeMenuBuilder() {
    UiMenuPanel({
      items: this.sourceTypeMenuItems(),
      panelWidth: 160,
      onSelect: (key: string) => {
        this.sourceTypeMenuVisible = false;
        this.dispatch(bookSourceEditIntentSetSourceType(Number(key)));
      }
    })
  }

  // @BuilderParam 槽位须传 @Builder 方法引用；内联 lambda 直接实例化 struct 会
  // 在运行时变成裸构造函数调用（class constructor cannot called without 'new'）。
  @Builder editNavSlot() {
    // 上游 BookSourceEditScreen.kt:92 navigationIcon = TopBarNavigationButton { onIntent(RequestBack) }：
    // dirty 时弹「退出」确认框，否则直接 Finish。
    TopBarBackButton({ onSelect: () => { this.dispatch(bookSourceEditIntentRequestBack()); } })
  }

  @Builder editActionsSlot() {
    // 上游 :101-110 顺序：BugReport（保存并调试）在前、MoreVert（更多）在后。
    // accessibility 文案按上游 contentDescription：debug_source = 「调试源」、more_menu = 「更多菜单」。
    TopBarButton({
      icon: 'bugReport', showDivider: false, accessibilityLabel: Strings.get('debug_source'),
      onSelect: () => { this.dispatch(bookSourceEditIntentSaveAndDebug()); }
    })
    // 「更多」是下拉菜单不是底部弹层：上游 BookSourceEditScreen.kt:382 用 RoundDropdownMenu。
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

  /**
   * 顶栏折叠：按滚动偏移算连续进度，对齐 M3 `collapsedFraction = heightOffset / heightOffsetLimit`
   * （androidx AppBar.kt:2106-2110）。上游由 nestedScroll 直接驱动 heightOffset，
   * 这里拿 ArkUI 的 Scroll 偏移折算：滚过下行（展开标题区）的全部高度即视为完全收起。
   * 不挂 animateTo —— 上游随手指连续变化，加动画反而滞后。
   */
  private updateHeaderOffset(scroller: Scroller): void {
    const offset = scroller.currentOffset().yOffset;
    // 下行高度 = 展开高 - 收起高（112/136 - 64），与 AppBar.kt:2920 的 height 实参同义。
    const limit = this.collapsedHeaderLimit();
    const next = limit > 0 ? Math.min(1, Math.max(0, offset / limit)) : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerCollapseFraction) > 0.001) {
      this.headerCollapseFraction = next;
    }
    // 布尔折叠仍保留：其它依赖 collapsed 的判定（无障碍、点击区）继续可用。
    const shouldCollapse = offset > limit * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  /** 折叠分母：展开高与收起高的差。 */
  private collapsedHeaderLimit(): number {
    const expanded = TOP_BAR_EXPANDED_HEIGHT;
    return expanded - TOP_BAR_COLLAPSED_HEIGHT;
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppTopBar({
          // 上游 BookSourceEditScreen.kt:90-91 标题恒为 edit_book_source「编辑书源」，不区分新建。
          title: Strings.get('edit_book_source'),
          hasNavigation: true,
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerCollapseFraction,
          navigationIcon: () => { this.editNavSlot() },
          actions: () => { this.editActionsSlot() }
        })

        Stack({ alignContent: Alignment.BottomEnd }) {
          Tabs({ barPosition: BarPosition.Start, index: this.selectedTabIndex() }) {
            ForEach(BOOK_SOURCE_EDIT_TABS, (tab: string, index: number) => {
              TabContent() {
                Scroll(this.tabScrollers[index]) {
                  Column({ space: 12 }) {
                    if (index === 0) {
                      this.OptionsGrid()
                    }
                    ForEach(this.currentFields(), (field: BookSourceEditFieldUi) => {
                      this.FieldCard(field)
                    },
                    // key 带上值：ArkUI 的 ForEach 只重建 key 变化的项，
                    // 只用 path 作 key 时字段值改了卡片不会刷新。
                    (field: BookSourceEditFieldUi) => `${field.path}#${field.value}`)
                  }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 96 })
                }.width('100%').layoutWeight(1).scrollBar(BarState.Off)
                  .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
                  .onScroll(() => { this.updateHeaderOffset(this.tabScrollers[index]); })
              }.tabBar(this.tabCard(bookSourceEditTabTitle(tab), index))
            }, (tab: string) => tab)
          }
          .onChange((index: number) => {
            const tab: string | undefined = BOOK_SOURCE_EDIT_TABS[index];
            if (tab !== undefined && tab !== this.uiState.selectedTab) {
              this.dispatch(bookSourceEditIntentSelectTab(tab));
            }
          })
          .width('100%').height('100%')
          .barMode(BarMode.Scrollable)

          // 右下保存 FAB：上游 AppFloatingActionButton(onClick = onIntent(Save))。
          AppFab({
            icon: 'profileSave',
            fabAccessibilityText: Strings.get('action_save'),
            onFabClick: () => { this.dispatch(bookSourceEditIntentSave()); }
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
            onDisappear: () => { this.dispatch(bookSourceEditIntentDismissSheet()); }
          })
        }
        .layoutWeight(1)
        // 帮助 sheet 挂内层 Stack（上游 MarkdownSheet 走 AppModalBottomSheet）。
        .bindSheet(this.activeSheetKind === 'Help', this.HelpSheetBuilder(), {
          backgroundColor: this.themeColorSurfaceTertiary,
          height: SheetSize.FIT_CONTENT,
          // 上游 AppModalBottomSheet 的 M3 分支只画 DragHandle、无右上关闭按钮。
          showClose: false,
          onDisappear: () => { this.dispatch(bookSourceEditIntentDismissSheet()); }
        })
      }
      .width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : this.themeColorSurfacePrimary)
      // 字段 sheet 挂最外层 Column。上游 SourceEditFieldSheet 同样去掉了「取消/确认」按钮，
      // 因此必须保留遮罩可点，否则 sheet 打开后无关闭途径。
      .bindSheet(this.editingFieldPath.length > 0, this.FieldSheetBuilder(), {
        backgroundColor: this.themeColorSurfaceTertiary,
        height: SheetSize.FIT_CONTENT,
        showClose: false,
        // 上游 SourceEditFieldSheet 无「取消/确认」按钮，唯一关闭途径是点遮罩，
        // 因此这里必须让遮罩吃掉点击（enableOutsideInteractive=false 即默认行为）。
        onDisappear: () => { this.editingFieldPath = ''; }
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
        onDisappear: () => { this.dispatch(bookSourceEditIntentDismissSheet()); }
      })

      // 未保存退出确认：上游 AppAlertDialog(show = activeDialog == ConfirmDiscard)，
      // 确认「是」= DismissDialog（留在页面），「否」= DiscardChanges（放弃并退出）。
      if (this.confirmDiscardVisible) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width('100%').height('100%')
            .backgroundColor('#52000000')
            .onClick(() => { this.dispatch(bookSourceEditIntentDismissDialog()); })
            .accessibilityLevel('no')
          AppAlertDialog({
            title: Strings.get('exit'),
            text: Strings.get('exit_no_save'),
            confirmText: Strings.get('yes'),
            dismissText: Strings.get('no'),
            onConfirm: () => { this.dispatch(bookSourceEditIntentDismissDialog()); },
            onDismiss: () => { this.dispatch(bookSourceEditIntentDiscardChanges()); }
          })
        }.width('100%').height('100%')
      }
    }
    .width('100%').height('100%')
  }

  /**
   * M3 分段 tab（AppTabRow.kt:40-56 的 PrimaryScrollableTabRow）：
   * 透明底、无分隔线、选中字用 primary、未选用 onSurfaceVariant、指示条在选中段下方。
   */
  @Builder tabCard(label: string, index: number) {
    Column() {
      Text(label)
        .fontSize(LABEL_LARGE)
        .fontWeight(this.selectedTabIndex() === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.selectedTabIndex() === index ? this.themeColorAccent : this.themeColorTextSecondary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
      Row()
        .width(this.selectedTabIndex() === index ? 24 : 0)
        .height(3)
        .borderRadius(2)
        .backgroundColor(this.themeColorAccent)
        .margin({ top: 4 })
    }
    .justifyContent(FlexAlign.Center)
    .padding({ left: 8, right: 8, top: 8, bottom: 4 })
    .constraintSize({ minWidth: 0 })
  }

  /**
   * 字段编辑 sheet：对齐上游 SourceEditFieldSheet（:220-252）——
   * 单一 AppTextField（minLines4/maxLines24），按字段 label 作标题，实时回写、无确认/取消按钮。
   * onChange 直接发 UpdateField（上游 onValueChange 实时回写），关闭即完成。
   */
  @Builder FieldSheetBuilder() {
    Column() {
      Text(this.editingFieldLabel()).fontSize(TITLE_LARGE).fontColor(this.themeColorTextPrimary)
        .width('100%').padding({ left: 20, right: 20, top: 16, bottom: 8 })
      TextArea({ placeholder: this.editingFieldLabel(), text: this.editingFieldValue() })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .constraintSize({ minHeight: 96, maxHeight: 320 })
        .margin({ left: 20, right: 20, bottom: 20 })
        .onChange((value: string) => {
          this.dispatch(bookSourceEditIntentUpdateField(this.editingFieldPath, value));
        })
    }
    .width('100%').backgroundColor(this.themeColorSurfacePrimary)
  }

  /**
   * 源变量编辑面板：对齐上游 VariableEditorSheet（标题 + 右上保存 + variable 输入框 + 变量说明）。
   * 值的读写走容器 `CacheManager.getVariable/putVariable`，不再写进书源 JSON 的 variable 键。
   */
  @Builder VariableSheetBuilder() {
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
        .onClick(() => { this.dispatch(bookSourceEditIntentSaveVariable()); })
      }.width('100%').padding({ bottom: 12 })
      Text('variable').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').padding({ bottom: 6 })
      TextArea({ text: this.variableValue, placeholder: '' })
        .width('100%').constraintSize({ minHeight: 96, maxHeight: 200 })
        .fontSize(BODY_MEDIUM).fontColor(this.themeColorTextPrimary)
        .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(8)
        .onChange((value: string) => { this.dispatch(bookSourceEditIntentUpdateVariable(value)); })
      Text('变量说明').fontSize(LABEL_MEDIUM).fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextSecondary).width('100%')
        .padding({ top: 16, bottom: 6 })
      Scroll() {
        Text(this.variableComment).fontSize(BODY_MEDIUM).fontColor(this.themeColorTextSecondary)
          .width('100%').textAlign(TextAlign.Start)
          .copyOption(CopyOptions.LocalDevice)
      }.width('100%').constraintSize({ maxHeight: 200 })
    }.width('100%').padding({ left: 16, right: 16, top: 8, bottom: 16 })
  }

  /** 下拉菜单面板：Reuse UiMenuPanel（对齐 RoundDropdownMenu 的两层卡片结构）。 */
  @Builder MoreMenuPanel() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      panelWidth: 220,
      onSelect: (key: string) => { this.onMoreAction(key); }
    })
  }

  /**
   * 帮助弹层：对齐上游 BookSourceEditScreen.kt:184-190 的
   * `MarkdownSheet(title = R.string.help, content = helpSheet.content)`。
   */
  @Builder HelpSheetBuilder() {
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
   * 与书架页、书架管理页、阅读页同一个组件（上游也是公共 AppLogSheet）。
   */
  @Builder LogSheetBuilder() {
    AppLogSheet({
      show: true,
      onDismissRequest: () => { this.dispatch(bookSourceEditIntentDismissSheet()); }
    })
  }

  /** 剪贴板读取授权对话框内容（`PasteButton` 是唯一能拿到授权的入口）。 */
  @Builder PasteAuthContent() {
    Column({ space: 16 }) {
      Text('读取剪贴板需要一次授权')
        .fontSize(TITLE_MEDIUM).fontColor(this.themeColorTextPrimary)
      Row({ space: 12 }) {
        Button('取消')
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
}
