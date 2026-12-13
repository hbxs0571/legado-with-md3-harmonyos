/**
 * 替换规则编辑页，逐项对齐上游
 * `app/src/main/java/io/legado/app/ui/replace/edit/ReplaceEditScreen.kt`（484 行）。
 *
 * 结构（上游 `:203-358`）：顶栏（返回 / 键盘可见时的保存钮 / 更多菜单两项）
 * + 滚动内容九项（名称、分组、匹配规则、替换为、三个 chip、特定范围、排除范围、超时）
 * + 键盘可见时底部十个正则符号条 + 保存 FAB（键盘可见时隐藏）+ 分组管理对话框。
 *
 * 与上游的形态差异（不改变行为，逐条写明原因）：
 * - 上游 `AppTextField` 是 Material3 `TextField`（label 内嵌框内 + 底部 indicator）；
 *   本地没有同名组件，按 `BookInfoEditPage.ets:812-830` 的 `m3Input` 同形自建（同参数）。
 * - 上游 `ToggleChip` 是 Miuix `NormalCard` / `FilterChip` 双引擎组件，本地没有；
 *   本文件末尾 `ReplaceToggleChip` 按 Miuix 分支的度量自绘（圆角 12、选中
 *   secondaryContainer、选中前置 16dp 勾、labelMediumEmphasized、行内距 12）。
 * - 上游 `GroupSelector` 里的 `AppTextField` 是**可编辑**的（`onValueChange = onGroupChange`），
 *   用户可以直接输入新分组名——这也是本地分组唯一的新增途径。本地同样做成可编辑
 *   `TextInput`，但下拉菜单改由右侧展开箭头触发：`ExposedDropdownMenuBox` 的
 *   `menuAnchor(PrimaryEditable, true)` 让整个框点击即展开，ArkUI 没有等价物，
 *   若整框可点就再也聚焦不到输入框、无法输入新分组。
 * - 上游 `CheckboxItem` 本地没有，用 `Checkbox` + 整行可点自绘（同
 *   `ChangeSourceMigrationOptionsSheet.ets:124-149` 的既有做法）。
 * - **粘贴规则走 `PasteButton` 授权**。上游 `Context.getClipText()` 无授权限制；鸿蒙
 *   API 12+ 直接 `getData()` 在部分设备读不到内容，唯一合规路径是 `PasteButton`
 *   （先例 `RssSourceEditPage.ets:296-356`）。因此页面拦截「粘贴规则」菜单项，授权后把
 *   文本交给容器 `applyPastedRuleText()`，而不是发 `PasteRule` intent —— 后者在容器里
 *   仍保留（含 `getData()` 兜底路径），页面不再走它，否则会误报「剪贴板没有内容」。
 * - **新建规则默认不作用于正文**。上游 `ReplaceEditRoute.isScopeContent` 默认 false，
 *   新建分支直接照抄（`ReplaceEditViewModel.kt:62-84`），所以默认只勾「标题」不勾「内容」；
 *   旧内联页曾把新建默认改成 `scopeContent = true`，本轮按上游对齐，由调用方
 *   （`Index.openReplaceRuleEditorWithPattern`，对应上游划词入口）显式传 `isScopeContent`。
 * - 上游 `QuickInputBar` 是 `BottomAppBar` + `AssistChip`；本地 `BottomAppBar` 与
 *   `AssistChip` 都没有，用横滑 `Scroll` + 圆角 `Text` 承载同一批符号（度量照 M3
 *   AssistChip：高 32、圆角 8、labelLarge、右间距 8），行为一致（点击即追加到光标处）。
 */
import { window } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { AppTopBar, TopBarBackButton, TopBarButton, TOP_BAR_COLLAPSED_HEIGHT, TOP_BAR_EXPANDED_HEIGHT } from '../components/TopBar';
import { AppFab } from '../components/booksource/AppFab';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { AppGlyph } from '../components/AppGlyph';
import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import {
  LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_EMPHASIZED, TITLE_MEDIUM, TYPE_SCALE_BODY_LARGE
} from '../components/typography/TypographyTokens';
import {
  ReplaceEditEffect, ReplaceEditIntent, ReplaceEditUiState,
  emptyReplaceEditUiState,
  replaceEditIntentCopyRule, replaceEditIntentDeleteGroups,
  replaceEditIntentInsertTextAtCursor, replaceEditIntentOnExcludeScopeChange,
  replaceEditIntentOnGroupChange, replaceEditIntentOnNameChange,
  replaceEditIntentOnPatternChange, replaceEditIntentOnRegexChange,
  replaceEditIntentOnReplacementChange, replaceEditIntentOnScopeChange,
  replaceEditIntentOnScopeContentChange, replaceEditIntentOnScopeTitleChange,
  replaceEditIntentOnTimeoutChange, replaceEditIntentSave,
  replaceEditIntentSetActiveField, replaceEditIntentToggleGroupDialog
} from '../domain/contract/ReplaceEditContract';
import { ActiveField } from '../domain/contract/ReplaceEditContract';
import { ReplaceEditRouteParams, ReplaceEditViewModel } from '../viewmodel/ReplaceEditViewModel';
import { Strings } from '../lib/Strings';

/** 上游 `Spacer(Modifier.height(120.dp))`（`ReplaceEditScreen.kt:347`）：内容底部留白。 */
const CONTENT_BOTTOM_SPACER: number = 120;
/** 上游 `AppTextField` 的 Material3 默认 shape：4dp 圆角（`TextFieldDefaults.shape`）。 */
const FIELD_RADIUS: number = 4;
/** 上游 `AppTextField` 单行高度，取本地 `BookInfoEditPage` 的同一常量（56）。 */
const FIELD_MIN_HEIGHT: number = 56;
/** 上游 `Row` 内三个 chip 的水平间距 `Spacer(Modifier.width(8.dp))`（`:292`）。 */
const CHIP_GAP: number = 8;
/** 上游 `QuickInputBar` 的符号表（`:468`），顺序照抄。 */
const QUICK_SYMBOLS: string[] = ['.*', '\\d+', '\\w+', '[]', '()', '^', '$', '|', '{}', '<>'];
/** 上游 `AssistChip` 默认高度（M3 `AssistChipDefaults.Height` = 32dp）。 */
const QUICK_SYMBOL_HEIGHT: number = 32;
/** 上游 `AssistChip` 的 `Modifier.padding(end = 8.dp)`（`:480`）。 */
const QUICK_SYMBOL_GAP: number = 8;
/** 符号条左右内距，上游 `contentPadding = PaddingValues(horizontal = 16.dp)`（`:474`）。 */
const QUICK_BAR_PADDING_H: number = 16;
/** 上游 `CheckboxItem` 的卡片圆角 12、行内距 12（`CheckboxItem.kt`）。 */
const CHECK_ROW_RADIUS: number = 12;
const CHECK_ROW_PADDING: number = 12;
/** 复选框边长，与 `ChangeSourceMigrationOptionsSheet` 的 `CHECK_SIZE` 同值。 */
const CHECK_SIZE: number = 20;
/** 复选框与标题的间距（上游 `Column(Modifier.padding(start = 12.dp))`）。 */
const CHECK_TITLE_GAP: number = 12;
/** 分组管理对话框里多选行的纵向间距（上游 `Arrangement.spacedBy(2.dp)`，`:434`）。 */
const CHECK_ROW_GAP: number = 2;
/** 顶栏折叠分母：展开高与收起高之差。 */
const HEADER_COLLAPSE_LIMIT: number = TOP_BAR_EXPANDED_HEIGHT - TOP_BAR_COLLAPSED_HEIGHT;

/**
 * 上游 `ToggleChip` 的本地形态（Miuix 分支，`ToggleChip.kt:41-100`）。
 *
 * 度量逐项照抄：卡片圆角 12、卡片纵向留 2、行内水平 12、文字纵向 8、
 * 选中时前置 16dp 勾并留 8dp 间距、文字 labelMediumEmphasized、单行不折行；
 * 容器色选中 `secondaryContainer`、未选 `surfaceContainer`。
 */
@Component
struct ReplaceToggleChip {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E1EC';
  @StorageProp('themeColorSurfaceContainer') themeColorSurfaceContainer: string = '#F1F2F6';

  @Prop label: string = '';
  @Prop selected: boolean = false;
  /** 上游 `checkedContentDescription`：读屏在选中态读这句。 */
  @Prop checkedLabel: string = '';
  onToggle: () => void = () => {};

  build() {
    Row() {
      // 上游 `AnimatedVisibility(visible = selected) { Icon(Icons.Default.Check, Modifier.padding(end = 8.dp).size(16.dp)) }`。
      if (this.selected) {
        AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.themeColorAccent })
          .margin({ right: 8 })
      }
      Text(this.label)
        .fontSize(LABEL_MEDIUM_EMPHASIZED)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColorTextPrimary)
        .maxLines(1)
        .padding({ top: 8, bottom: 8 })
    }
    .padding({ left: 12, right: 12 })
    .borderRadius(12)
    .backgroundColor(this.selected ? this.themeColorSecondaryContainer : this.themeColorSurfaceContainer)
    .margin({ top: 2, bottom: 2 })
    .accessibilityText(this.label)
    .accessibilityChecked(this.selected)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
    .onClick(() => { this.onToggle(); })
  }
}

@Component
export struct ReplaceEditPage {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#F5F6F8';
  @StorageProp('themeColorSurfaceInput') themeColorSurfaceInput: string = '#E2E3D8';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  /** 上游 `CheckboxItem` 选中态容器色取 `secondaryContainer`（`CheckboxItem.kt:38`）。 */
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#E3E1EC';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @StorageProp('appTopInset') appTopInset: number = 0;

  /**
   * 进入时携带的路由参数，逐项对应上游 `ReplaceEditRoute`（`ReplaceEditRoute.kt`）：
   * `id > 0` 为编辑已有规则，`id <= 0` 为新建并按其余字段预填。
   *
   * 用 `@Watch` 在任一字段变化时重建容器：上游用 `koinViewModel(key = sessionId)`
   * 保证每次导航拿到新容器，本地由页面自己重绑。
   */
  @Prop @Watch('onRouteChanged') routeId: number = -1;
  @Prop @Watch('onRouteChanged') routePattern: string = '';
  @Prop @Watch('onRouteChanged') routeIsRegex: boolean = false;
  @Prop @Watch('onRouteChanged') routeScope: string = '';
  @Prop @Watch('onRouteChanged') routeIsScopeTitle: boolean = false;
  @Prop @Watch('onRouteChanged') routeIsScopeContent: boolean = false;
  /** 上游 `ReplaceEditRouteScreen(onBack)`：不保存直接返回。 */
  onBack: () => void = () => {};
  /** 上游 `toastOnUi(effect.message)`。 */
  onToast: (message: string) => void = (_message: string) => {};

  /** 容器 UiState（每次 mutate 整体替换，ArkUI @State 只跟踪一层）。 */
  @State private uiState: ReplaceEditUiState = emptyReplaceEditUiState();
  /** 顶栏连续折叠进度 0..1，等价 M3 `collapsedFraction`。 */
  @State private headerCollapseFraction: number = 0;
  @State private collapsedHeader: boolean = false;
  /** 更多菜单（拷贝规则 / 粘贴规则）的展开态。 */
  @State private moreMenuVisible: boolean = false;
  /** 分组下拉的展开态。 */
  @State private groupMenuVisible: boolean = false;
  /** 分组管理对话框里已勾选的分组名（上游 `remember(show) { mutableStateOf(emptySet()) }`）。 */
  @State private selectedGroups: string[] = [];
  /** 键盘是否弹起：决定符号条与保存钮/FAB 的显隐（上游 `keyboardAsState()`）。 */
  @State private keyboardVisible: boolean = false;

  /** 容器实例。 */
  private model: ReplaceEditViewModel | undefined = undefined;
  private settingsScroller: Scroller = new Scroller();
  /** 键盘高度监听（本地没有 `WindowInsets.ime`，只能监听窗口事件）。 */
  private editWindow: window.Window | undefined = undefined;
  private keyboardListener: ((height: number) => void) | undefined = undefined;
  /** 剪贴板读取授权对话框的句柄与内容构建器（`-1` 表示未打开）。 */
  private pasteAuthDialogId: number = -1;
  private pasteAuthDialogBuilder: (() => void) | undefined = undefined;
  /**
   * 上一次绑定时用的路由键。
   *
   * 六个 `@Prop` 都挂了 `@Watch('onRouteChanged')`：宿主一次性改多个路由字段时会连续触发
   * 多次回调，每次重建容器既是浪费也会打断正在进行的保存。这里用路由键去重，
   * 只有参数真的变了才重建（等价上游 `koinViewModel(key = sessionId)` 只在 key 变时新建）。
   */
  private lastRouteKey: string = '';

  aboutToAppear(): void {
    this.bindKeyboardListener();
    this.bindModel();
  }

  aboutToDisappear(): void {
    this.closePasteAuthDialog();
    this.unbindKeyboardListener();
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
    }
    this.model = undefined;
  }

  /** 路由参数变化即重建容器（对应上游 `koinViewModel(key = sessionId)` 的新实例语义）。 */
  onRouteChanged(): void {
    const key: string = this.routeKey();
    if (key === this.lastRouteKey) {
      return;
    }
    this.closePasteAuthDialog();
    const model = this.model;
    if (model !== undefined) {
      model.dispose();
    }
    this.model = undefined;
    this.selectedGroups = [];
    this.bindModel();
  }

  /** 路由键：六个路由字段拼成一串，用于判断「参数是否真的变了」。 */
  private routeKey(): string {
    return `${this.routeId}|${this.routePattern}|${this.routeIsRegex}|${this.routeScope}`
      + `|${this.routeIsScopeTitle}|${this.routeIsScopeContent}`;
  }

  private routeParams(): ReplaceEditRouteParams {
    return {
      id: this.routeId,
      pattern: this.routePattern,
      isRegex: this.routeIsRegex,
      scope: this.routeScope,
      isScopeTitle: this.routeIsScopeTitle,
      isScopeContent: this.routeIsScopeContent
    };
  }

  private bindModel(): void {
    if (this.model !== undefined) {
      return;
    }
    this.lastRouteKey = this.routeKey();
    const model = new ReplaceEditViewModel(this.routeParams());
    this.model = model;
    model.bindStateSink((state: ReplaceEditUiState): void => { this.applyUiState(state); });
    model.bindEffectSink((effect: ReplaceEditEffect): void => { this.handleEffect(effect); });
    model.initialize(this.getUIContext().getHostContext());
  }

  private applyUiState(state: ReplaceEditUiState): void {
    this.uiState = state;
    // 对话框关掉时清掉勾选，对应上游 `remember(show) { ... }` 在 show 变化时重置。
    if (!state.showGroupDialog && this.selectedGroups.length > 0) {
      this.selectedGroups = [];
    }
  }

  private dispatch(intent: ReplaceEditIntent): void {
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.onIntent(intent);
  }

  /** 上游 `LaunchedEffect(Unit) { effects.collectLatest { ... } }`（`ReplaceEditScreen.kt:95-102`）。 */
  private handleEffect(effect: ReplaceEditEffect): void {
    if (effect.kind === 'NavigateBack') {
      this.onBack();
      return;
    }
    if (effect.kind === 'ShowMessage') {
      this.onToast(effect.message);
    }
  }

  // ── 键盘 ────────────────────────────────────────────────────────────────

  /**
   * 上游 `keyboardAsState()` = `WindowInsets.ime.getBottom(...) > 0`。
   * ArkUI 没有该 Insets API（全仓 `imePadding` 0 命中），用 `window.on('keyboardHeightChange')`
   * 换算成 vp 后判非零，与 `BookInfoEditPage.ets:258-279` 同一套做法。
   */
  private bindKeyboardListener(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    window.getLastWindow(context).then((targetWindow: window.Window) => {
      this.editWindow = targetWindow;
      this.keyboardListener = (height: number): void => {
        const density: number = this.getUIContext().vp2px(1) || 1;
        const vp: number = density > 0 ? Math.round(height / density) : 0;
        const visible: boolean = vp > 0;
        if (visible !== this.keyboardVisible) {
          this.keyboardVisible = visible;
        }
      };
      targetWindow.on('keyboardHeightChange', this.keyboardListener);
    }).catch(() => {});
  }

  private unbindKeyboardListener(): void {
    if (this.editWindow !== undefined && this.keyboardListener !== undefined) {
      this.editWindow.off('keyboardHeightChange', this.keyboardListener);
    }
    this.editWindow = undefined;
    this.keyboardListener = undefined;
  }

  /** 上游 `focusManager.clearFocus(force = true)` + `keyboardController?.hide()`。 */
  private clearFocusAndHideKeyboard(): void {
    this.getUIContext().getFocusController().clearFocus();
  }

  /** 上游 `val onSave = { clearFocus; hideKeyboard; onIntent(Save) }`（`:129-133`）。 */
  private onSave(): void {
    this.clearFocusAndHideKeyboard();
    this.dispatch(replaceEditIntentSave());
  }

  /** 上游 `navigationIcon = TopBarNavigationButton { clearFocus; hideKeyboard; onBack() }`（`:142-148`）。 */
  private onNavigateBack(): void {
    this.clearFocusAndHideKeyboard();
    this.onBack();
  }

  // ── 剪贴板授权 ──────────────────────────────────────────────────────────

  /**
   * 打开剪贴板读取授权对话框（鸿蒙唯一合规的读取路径，见文件头）。
   * 形态照 `RssSourceEditPage.ets:296-322`。
   */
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
   * 授权通过后读剪贴板并交给容器解析（上游 `ReplaceEditIntent.PasteRule` 的读取段）。
   *
   * 不能用 `getPrimaryText()`：剪贴板里没有 text/plain 记录时它返回 undefined，
   * 必须按记录条数取第 0 条再 `toPlainText()`（先例 `RssSourceEditPage.ets:330-356`）。
   */
  private async pasteFromClipboard(result: PasteButtonOnClickResult): Promise<void> {
    this.closePasteAuthDialog();
    if (result !== PasteButtonOnClickResult.SUCCESS) {
      this.onToast(Strings.get('clipboard_empty'));
      return;
    }
    let text: string = '';
    try {
      const data: pasteboard.PasteData = await pasteboard.getSystemPasteboard().getData();
      const count: number = data.getRecordCount();
      if (count > 0) {
        text = data.getRecord(0).toPlainText();
      }
    } catch (error) {
      console.warn('读取剪贴板失败:', error);
      text = '';
    }
    const model = this.model;
    if (model === undefined) {
      return;
    }
    model.applyPastedRuleText(text);
  }

  // ── 取值 ────────────────────────────────────────────────────────────────

  /** 上游 `state.id > 0 ? edit_replace_rule : add_replace_rule`（`:140`）。 */
  private pageTitle(): string {
    return Strings.get(this.uiState.id > 0 ? 'edit_replace_rule' : 'add_replace_rule');
  }

  /** 上游 `allGroups.filter { it != "默认" }`（`:353`）：对话框里不列默认分组。 */
  private manageableGroups(): string[] {
    const groups: string[] = [];
    this.uiState.allGroups.forEach((group: string) => {
      if (group.length > 0 && group !== '默认') {
        groups.push(group);
      }
    });
    return groups;
  }

  private isGroupSelected(group: string): boolean {
    return this.selectedGroups.includes(group);
  }

  /** 勾选/取消一行（上游 `selectedGroups ± group`）。 */
  private toggleGroupSelection(group: string): void {
    const next: string[] = [];
    let found: boolean = false;
    this.selectedGroups.forEach((item: string) => {
      if (item === group) {
        found = true;
      } else {
        next.push(item);
      }
    });
    if (!found) {
      next.push(group);
    }
    this.selectedGroups = next;
  }

  /** 分组下拉的菜单项（上游 `allGroups.forEach { RoundDropdownMenuItem(it) }`）。 */
  private groupMenuItems(): UiMenuItem[] {
    const items: UiMenuItem[] = [];
    this.uiState.allGroups.forEach((group: string) => {
      items.push({ key: group, title: group, selected: group === this.uiState.group });
    });
    return items;
  }

  /** 更多菜单两项（上游 `:170-184`：copy_rule / paste_rule）。 */
  private moreMenuItems(): UiMenuItem[] {
    return [
      { key: 'copy', title: Strings.get('copy_rule') },
      { key: 'paste', title: Strings.get('paste_rule') }
    ];
  }

  private onMoreMenuSelect(key: string): void {
    this.moreMenuVisible = false;
    if (key === 'copy') {
      this.dispatch(replaceEditIntentCopyRule());
      return;
    }
    if (key === 'paste') {
      // 不走 `PasteRule` intent：鸿蒙必须先经 PasteButton 授权才能读剪贴板（见文件头）。
      this.openPasteAuthDialog();
    }
  }

  private inputSurface(): string {
    return this.themePureBlack ? '#141414' : this.themeColorSurfaceInput;
  }

  /** 顶栏连续折叠进度（对齐 M3 `collapsedFraction = heightOffset / heightOffsetLimit`）。 */
  private updateHeaderOffset(): void {
    const offset: number = this.settingsScroller.currentOffset().yOffset;
    const next: number = HEADER_COLLAPSE_LIMIT > 0
      ? Math.min(1, Math.max(0, offset / HEADER_COLLAPSE_LIMIT))
      : (offset > 0 ? 1 : 0);
    if (Math.abs(next - this.headerCollapseFraction) > 0.001) {
      this.headerCollapseFraction = next;
    }
    const shouldCollapse: boolean = offset > HEADER_COLLAPSE_LIMIT * 0.5;
    if (shouldCollapse !== this.collapsedHeader) {
      this.collapsedHeader = shouldCollapse;
    }
  }

  // ── 顶栏槽位 ────────────────────────────────────────────────────────────

  @Builder
  private navSlot() {
    TopBarBackButton({ onSelect: () => { this.onNavigateBack(); } })
  }

  /** 上游 `:150-186`：键盘可见时的保存钮 + 更多菜单。 */
  @Builder
  private actionsSlot() {
    if (this.keyboardVisible) {
      TopBarButton({
        icon: 'profileSave',
        showDivider: false,
        accessibilityLabel: Strings.get('action_save'),
        onSelect: () => { this.onSave(); }
      })
    }
    Stack() {
      TopBarButton({
        icon: 'more',
        showDivider: false,
        accessibilityLabel: Strings.get('more_actions'),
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

  @Builder
  private MoreMenuPanel() {
    UiMenuPanel({
      items: this.moreMenuItems(),
      onSelect: (key: string) => { this.onMoreMenuSelect(key); }
    })
  }

  // ── 内容 ────────────────────────────────────────────────────────────────

  /**
   * 单行输入框，对齐上游 `AppTextField`（Material3 `TextFieldDefaults.shape`）：
   * label 内嵌在框内左上、底部一条 indicator、4dp 圆角、最小高 56。
   *
   * 与 `BookInfoEditPage.ets:812-830` 的 `m3Input` 同形；`field` 非 `ActiveField.None`
   * 时聚焦即 `SetActiveField`（上游每个字段各自的 `onFocusChanged`）。
   */
  @Builder
  private Field(label: string, value: string, placeholder: string, field: ActiveField,
    onChange: (text: string) => void) {
    Column() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
        .width('100%').margin({ bottom: 2 })
      TextInput({ text: value, placeholder: placeholder })
        .fontSize(TYPE_SCALE_BODY_LARGE).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0, top: 0, bottom: 6 })
        .height(30)
        .onChange((text: string) => { onChange(text); })
        .onFocus(() => {
          if (field !== ActiveField.None) {
            this.dispatch(replaceEditIntentSetActiveField(field));
          }
        })
      // indicator：material3 未聚焦时是一条 outline 色细线。
      Row().width('100%').height(1).backgroundColor(this.themeColorTextTertiary)
    }
    .width('100%').constraintSize({ minHeight: FIELD_MIN_HEIGHT })
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor(this.inputSurface()).borderRadius(FIELD_RADIUS)
  }

  /**
   * 分组选择器，对齐上游 `GroupSelector`（`:364-414`）：
   * 可编辑的分组输入框（`onValueChange = OnGroupChange`）+ 展开箭头 + 右侧分组管理按钮。
   *
   * 差异见文件头：菜单改由展开箭头触发，输入框保留可编辑（上游靠 `menuAnchor` 两者共存）。
   */
  @Builder
  private GroupSelector() {
    Row() {
      Column() {
        Text(Strings.get('group')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextTertiary)
          .width('100%').margin({ bottom: 2 })
        Row() {
          TextInput({ text: this.uiState.group, placeholder: '默认' })
            .fontSize(TYPE_SCALE_BODY_LARGE).fontColor(this.themeColorTextPrimary)
            .placeholderColor(this.themeColorTextTertiary)
            .backgroundColor(Color.Transparent)
            .padding({ left: 0, right: 0, top: 0, bottom: 6 })
            .height(30)
            .layoutWeight(1)
            .onChange((text: string) => { this.dispatch(replaceEditIntentOnGroupChange(text)); })
          // 上游 `trailingIcon = ExposedDropdownMenuDefaults.TrailingIcon(expanded)`。
          Stack({ alignContent: Alignment.Center }) {
            AppGlyph({ name: 'profileExpandMore', glyphSize: 20, tint: this.themeColorTextSecondary })
          }
          .width(32).height(32)
          .onClick(() => { this.groupMenuVisible = !this.groupMenuVisible; })
          .accessibilityText(Strings.get('group'))
          .bindPopup(this.groupMenuVisible, {
            builder: () => { this.GroupMenuPanel(); },
            placement: Placement.Bottom,
            enableArrow: false,
            autoCancel: true,
            onStateChange: (event: PopupStateChangeParam) => {
              if (!event.isVisible) { this.groupMenuVisible = false; }
            }
          })
        }.width('100%')
        Row().width('100%').height(1).backgroundColor(this.themeColorTextTertiary)
      }
      .layoutWeight(1).constraintSize({ minHeight: FIELD_MIN_HEIGHT })
      .padding({ left: 16, right: 8, top: 8, bottom: 8 })
      .backgroundColor(this.inputSurface()).borderRadius(FIELD_RADIUS)

      // 上游 `MediumPlainButton(icon = Icons.Default.Settings, contentDescription = group_management)`。
      Stack({ alignContent: Alignment.Center }) {
        AppGlyph({ name: 'profileSettings', glyphSize: 22, tint: this.themeColorTextSecondary })
      }
      .width(48).height(FIELD_MIN_HEIGHT)
      .margin({ left: 8 })
      .borderRadius(12)
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
      .onClick(() => { this.dispatch(replaceEditIntentToggleGroupDialog(true)); })
      .accessibilityText(Strings.get('group_management'))
    }
    .width('100%')
  }

  @Builder
  private GroupMenuPanel() {
    UiMenuPanel({
      items: this.groupMenuItems(),
      onSelect: (key: string) => {
        this.groupMenuVisible = false;
        this.dispatch(replaceEditIntentOnGroupChange(key));
      }
    })
  }

  /** 上游 `:280-310` 的三个 chip 行：标题 / 内容 / 使用正则。 */
  @Builder
  private ScopeChipRow() {
    Row() {
      ReplaceToggleChip({
        label: Strings.get('title'),
        selected: this.uiState.scopeTitle,
        checkedLabel: Strings.get('title'),
        onToggle: () => { this.dispatch(replaceEditIntentOnScopeTitleChange(!this.uiState.scopeTitle)); }
      })
      Blank().width(CHIP_GAP)
      ReplaceToggleChip({
        label: Strings.get('content'),
        selected: this.uiState.scopeContent,
        checkedLabel: Strings.get('content'),
        onToggle: () => { this.dispatch(replaceEditIntentOnScopeContentChange(!this.uiState.scopeContent)); }
      })
      Blank().layoutWeight(1)
      ReplaceToggleChip({
        label: Strings.get('use_regex'),
        selected: this.uiState.isRegex,
        checkedLabel: Strings.get('regex_enabled'),
        onToggle: () => { this.dispatch(replaceEditIntentOnRegexChange(!this.uiState.isRegex)); }
      })
    }
    .width('100%')
  }

  /**
   * 键盘可见时的正则符号条，对齐上游 `QuickInputBar`（`:464-484`）：
   * 十个符号横滑、点击追加到当前聚焦字段。
   */
  @Builder
  private QuickInputBar() {
    Scroll() {
      Row() {
        ForEach(QUICK_SYMBOLS, (symbol: string) => {
          Text(symbol)
            .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
            .height(QUICK_SYMBOL_HEIGHT)
            .padding({ left: 12, right: 12 })
            .borderRadius(8)
            .backgroundColor(this.inputSurface())
            .margin({ right: QUICK_SYMBOL_GAP })
            .onClick(() => { this.dispatch(replaceEditIntentInsertTextAtCursor(symbol)); })
        }, (symbol: string) => symbol)
      }
      .padding({ left: QUICK_BAR_PADDING_H, right: QUICK_BAR_PADDING_H, top: 8, bottom: 8 })
    }
    .width('100%')
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : this.themeColorSurfacePrimary)
  }

  /**
   * 分组管理对话框，对齐上游 `ManageGroupDialog`（`:417-461`）：
   * 标题「分组管理」、正文是除「默认」外的分组多选、确认「删除选中」、取消「关闭」。
   */
  @Builder
  private GroupDialogContent() {
    if (this.manageableGroups().length === 0) {
      Text(Strings.get('no_other_groups'))
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary)
        .width('100%').textAlign(TextAlign.Start)
    } else {
      // 上游是 `Column(spacedBy 2.dp)`，外层 AppAlertDialog 的正文区有 320 高上限，
      // 分组多时必须能滚（上游正文区本身就是 verticalScroll）。
      Scroll() {
        Column({ space: CHECK_ROW_GAP }) {
          ForEach(this.manageableGroups(), (group: string) => {
            this.CheckboxRow(group)
          }, (group: string) => group)
        }.width('100%')
      }
      .width('100%').constraintSize({ maxHeight: 240 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.None)
      .align(Alignment.TopStart)
    }
  }

  /** 一行可勾选的分组，对齐上游 `CheckboxItem`（整行可点、方框自身不响应命中）。 */
  @Builder
  private CheckboxRow(group: string) {
    Row() {
      Checkbox({ name: group })
        .shape(CheckBoxShape.ROUNDED_SQUARE)
        .select(this.isGroupSelected(group))
        .selectedColor(this.themeColorAccent)
        .width(CHECK_SIZE).height(CHECK_SIZE)
        // 复选框自身关掉命中测试，点击统一交给整行，否则 ArkUI 的 Checkbox 会自己翻转
        // 视觉、与外部状态打架（`ChangeSourceMigrationOptionsSheet.ets:121-123` 同款踩坑）。
        .hitTestBehavior(HitTestMode.None)
      Text(group)
        .fontSize(LABEL_LARGE).fontColor(this.themeColorTextPrimary)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1).margin({ left: CHECK_TITLE_GAP })
    }
    .width('100%')
    .padding({ left: CHECK_ROW_PADDING, right: CHECK_ROW_PADDING, top: CHECK_ROW_PADDING, bottom: CHECK_ROW_PADDING })
    .borderRadius(CHECK_ROW_RADIUS)
    .backgroundColor(this.isGroupSelected(group) ? this.themeColorSecondaryContainer : this.themeColorSurfacePrimary)
    .accessibilityText(group)
    .accessibilityChecked(this.isGroupSelected(group))
    .onClick(() => { this.toggleGroupSelection(group); })
  }

  /** 剪贴板授权对话框内容（`PasteButton` 是唯一能拿到授权的入口）。 */
  @Builder
  private PasteAuthContent() {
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
          title: this.pageTitle(),
          hasNavigation: true,
          collapsed: this.collapsedHeader,
          collapseFraction: this.headerCollapseFraction,
          navigationIcon: () => { this.navSlot() },
          actions: () => { this.actionsSlot() }
        })

        Stack({ alignContent: Alignment.Bottom }) {
          Scroll(this.settingsScroller) {
            // 上游 `Column(spacedBy 16.dp)` + `padding(horizontal = 16.dp)`（`:225-231`）。
            Column({ space: 16 }) {
              this.Field(Strings.get('rule_name'), this.uiState.name, '', ActiveField.Name,
                (text: string) => { this.dispatch(replaceEditIntentOnNameChange(text)); })

              this.GroupSelector()

              this.Field(Strings.get('match_pattern'), this.uiState.pattern,
                Strings.get('input_regex_or_keyword'), ActiveField.Pattern,
                (text: string) => { this.dispatch(replaceEditIntentOnPatternChange(text)); })

              this.Field(Strings.get('replace_with'), this.uiState.replacement,
                Strings.get('input_replacement_or_group'), ActiveField.Replacement,
                (text: string) => { this.dispatch(replaceEditIntentOnReplacementChange(text)); })

              this.ScopeChipRow()

              this.Field(Strings.get('specific_scope'), this.uiState.scope,
                Strings.get('scope_hint'), ActiveField.Scope,
                (text: string) => { this.dispatch(replaceEditIntentOnScopeChange(text)); })

              this.Field(Strings.get('exclude_scope'), this.uiState.excludeScope,
                Strings.get('exclude_scope_hint'), ActiveField.Exclude,
                (text: string) => { this.dispatch(replaceEditIntentOnExcludeScopeChange(text)); })

              // 上游超时字段没有 `onFocusChanged`（`:338-345`），故传 ActiveField.None：
              // 聚焦它不会改变「插入到哪个字段」，与上游一致。
              this.Field(Strings.get('timeout_ms'), this.uiState.timeout, '3000', ActiveField.None,
                (text: string) => { this.dispatch(replaceEditIntentOnTimeoutChange(text)); })

              // 上游 `Spacer(Modifier.height(120.dp))`（`:347`）。
              Blank().height(CONTENT_BOTTOM_SPACER)
            }
            .width('100%')
            .padding({ left: 16, right: 16 })
          }
          .width('100%').height('100%')
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
          .onScroll(() => { this.updateHeaderOffset(); })

          // 上游 `AnimatedVisibility(isKeyboardVisible, slideIn/OutVertically, align BottomCenter, zIndex 1f)`。
          if (this.keyboardVisible) {
            this.QuickInputBar()
          }
        }
        .layoutWeight(1)
      }
      .width('100%').height('100%')
      .backgroundColor(this.themeAppBackground.length > 0 ? this.themeAppBackground : this.themeColorSurfacePrimary)

      // 上游 `AppFloatingActionButton(visible = !isKeyboardVisible, tooltipText = action_save)`（`:190-202`）。
      if (!this.keyboardVisible) {
        AppFab({
          icon: 'profileSave',
          fabAccessibilityText: Strings.get('action_save'),
          onFabClick: () => { this.onSave(); }
        })
        .margin({ right: 16, bottom: 16 })
      }

      // 分组管理对话框：常驻挂载 + visibility，保证关闭那一刻留得住退场动画与勾选草稿。
      AppAlertDialog({
        title: Strings.get('group_management'),
        confirmText: Strings.get('delete_selected'),
        dismissText: Strings.get('close'),
        onConfirm: () => {
          const groups: string[] = this.selectedGroups.slice();
          this.dispatch(replaceEditIntentDeleteGroups(groups));
        },
        onDismiss: () => { this.dispatch(replaceEditIntentToggleGroupDialog(false)); },
        content: () => { this.GroupDialogContent(); }
      })
        .visibility(this.uiState.showGroupDialog ? Visibility.Visible : Visibility.None)
    }
    .width('100%').height('100%')
  }
}
