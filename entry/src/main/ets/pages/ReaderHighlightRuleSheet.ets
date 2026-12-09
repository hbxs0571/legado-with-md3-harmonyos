import { UiSwitchControl } from '../components/UiSwitchControl';
import { AppGlyph, AppGlyphName } from '../components/AppGlyph';
import { AppAlertDialog } from '../components/AppAlertDialog';
import { DialogTextInput } from '../components/DialogInputs';
import { HighlightRuleImportPanel } from '../components/HighlightRuleImportPanel';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { fileIo, picker } from '@kit.CoreFileKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRuleEngine, configNamesOf, toConfigNameJson } from '../data/model/ReaderHighlightRuleEngine';
import {
  HighlightRuleConfigUiState, emptyHighlightRuleConfigUiState, ReadHighlightRuleEffect,
  ReadHighlightRuleIntent, readHighlightRuleIntentAdd, readHighlightRuleIntentEdit,
  readHighlightRuleIntentToggle, readHighlightRuleIntentSave, readHighlightRuleIntentDismissEdit,
  readHighlightRuleIntentRequestDelete, readHighlightRuleIntentConfirmDelete,
  readHighlightRuleIntentDismissDelete, readHighlightRuleIntentMove, readHighlightRuleIntentSaveOrder,
  readHighlightRuleIntentImportSource, readHighlightRuleIntentOpenImportPicker,
  readHighlightRuleIntentImportFileSelected, readHighlightRuleIntentCancelImport,
  readHighlightRuleIntentToggleImportSelection, readHighlightRuleIntentToggleImportAll,
  readHighlightRuleIntentSaveImported, readHighlightRuleIntentShowPresets,
  readHighlightRuleIntentExport, readHighlightRuleIntentExportAsUrl, readHighlightRuleIntentExportToFile
} from '../domain/contract/ReadHighlightRuleContract';
import { copyReaderHighlightRule, ReadHighlightRuleViewModel } from '../viewmodel/ReadHighlightRuleViewModel';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/**
 * 阅读高亮规则弹层（对齐上游 `ui/book/read/sheet/HighlightRuleConfigSheet.kt`）。
 *
 * 本页只做渲染与本地表单草稿：规则集、编辑/新建/删除三态、导入流程、预设比对全部由
 * `ReadHighlightRuleViewModel` 持有，页面通过 `dispatch` 发 Intent、通过 `stateSink` 收状态、
 * 通过 `effectSink` 收副作用（Toast / 拉起文件选择器 / 写剪贴板）。
 *
 * 编辑表单的逐字段草稿留在页面：上游 `HighlightRuleEditSheet` 用 `remember` 持有同一批字段，
 * 保存时才把整条规则交给容器（`SaveHighlightRule`），中途改动不落库。
 */
@Component
export struct ReaderHighlightRuleSheet {
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  // 批3：C 类字面量改走主题色位，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#1A1B21';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1B1C22';
  @StorageProp('themeColorOnPrimary') themeColorOnPrimary: string = '#1F3701';
  // 批5：错误红改走 error 色位，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorError') themeColorError: string = '#FFB4AB';
  @StorageProp('themeColorErrorContainer') themeColorErrorContainer: string = '#93000A';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop rules: ReaderHighlightRule[] = [];
  @Prop chapterLength: number = 0;
  // 批8 D 组（:923）：可选排版名（= 背景样式名）与当前排版名，供「应用排版」chip。
  @Prop configNames: string[] = [];
  @Prop currentConfigName: string = '';
  /** 单条模式：整块面板只编辑 rules[0] 这一条，不显示列表态与「新建/预设」入口（上游 CastBubbleSheet 用法）。 */
  @Prop singleMode: boolean = false;
  /** 是否显示「规则信息」分区（名称/正则/作用范围/启用/应用排版）。气泡弹层传 false，对齐上游 showRuleInfo。 */
  @Prop showRuleInfo: boolean = true;
  /** 容器状态：规则集 + 编辑/新建/删除三态 + 导入流程（上游 `HighlightRuleConfigUiState`）。 */
  @State uiState: HighlightRuleConfigUiState = emptyHighlightRuleConfigUiState();
  // —— 编辑表单草稿（上游 HighlightRuleEditSheet 的 remember 字段）——
  @State editId: string = '';
  @State editName: string = '';
  @State editPattern: string = '';
  @State editTextColor: string = '';
  @State editBackgroundColor: string = '';
  @State editUnderlineColor: string = '';
  @State editUnderlineMode: number = 0;
  /** 下划线粗细（dp），默认取上游 HighlightRule.kt:21 的 underlineWidth = 1f。 */
  @State editUnderlineWidth: number = 1;
  /** 下划线相对基线偏移（dp），默认取上游 HighlightRule.kt:22 的 underlineOffset = 2f。 */
  @State editUnderlineOffset: number = 2;
  /** 自定义 SVG 下划线（mode 5）的路径串，空串表示没配。 */
  @State editSvgPath: string = '';
  /** 作用范围：0 全部 / 1 标题 / 2 正文（上游 HighlightRuleEditSheet 的范围下拉）。默认取上游 HighlightRule.kt:15 的 TARGET_ALL。 */
  @State editTargetScope: number = 0;
  @State editEnabled: boolean = true;
  /** 批8 D 组（:923）：本规则适用的排版名列表；空 = 对所有排版生效（全局）。 */
  @State editConfigNames: string[] = [];
  /** 预览卡里用的示例文字。 */
  @State editSample: string = '这是一行示例正文，命中规则的部分会即时套用样式。';
  @State errorMessage: string = '';
  // 命中排版四值（上游 HighlightRuleEditSheet.kt:676-726），单位 dp
  @State editLetterSpacingBefore: number = 0;
  @State editLetterSpacingAfter: number = 0;
  @State editLineSpacingTop: number = 0;
  @State editLineSpacingBottom: number = 0;
  // 背景框边框：颜色串空串 = 不描边（与上游 borderColor == null 同义）
  @State editBorderColor: string = '';
  @State editBorderWidth: number = 1;
  @State editBorderRadius: number = 4;
  // 字体替换（上游 :781-793）：路径 + 字重 + 斜体 + 字号偏移（sp）
  @State editFontPath: string = '';
  @State editFontWeight: number = 400;
  @State editItalic: boolean = false;
  @State editFontSizeOffset: number = 0;
  // 文字背景图（上游 :551-673）：图源、四种填充、缩放、左右偏移
  @State editBgImage: string = '';
  @State editBgImageFit: number = 0;
  @State editBgImageScale: number = 1;
  @State editBgLengthOffsetLeft: number = 0;
  @State editBgLengthOffsetRight: number = 0;
  // 九宫格四条切线（0..1）与是否手调，对齐上游自动边框/手动切图两态
  @State editNpLeft: number = 0.1;
  @State editNpRight: number = 0.1;
  @State editNpTop: number = 0.1;
  @State editNpBottom: number = 0.1;
  /** 是否手动切九宫格；默认取上游 HighlightRule.kt:38 的 manualNineSlice = true。 */
  @State editManualNineSlice: boolean = true;
  @State ninePatchVisible: boolean = false;
  // —— 页面自身的浮层态（上游 HighlightRuleConfigSheet 的两个 remember 开关）——
  /** 导入方式选择弹层（上游 `FilePickerSheet`：系统文件选择器 / 输入 URL 两条路）。 */
  @State ioSheetVisible: boolean = false;
  /** 网络导入对话框（上游 `SourceInputDialog`）。 */
  @State sourceDialogVisible: boolean = false;
  @State draftSource: string = '';
  onDismiss: () => void = () => {};
  onSave: (rules: ReaderHighlightRule[]) => Promise<ReaderHighlightRule[]> =
    async (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> => rules;

  private model: ReadHighlightRuleViewModel | undefined = undefined;
  /** 当前编辑态的键（'' / 'new' / 'edit:<id>'），用于「状态换了才重灌表单」的边沿判断。 */
  private editorKeyValue: string = '';
  /** 拖动中的规则 id；松手时按它反查源下标。 */
  private dragRuleKey: string = '';
  private listScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const model: ReadHighlightRuleViewModel = new ReadHighlightRuleViewModel();
    this.model = model;
    model.bindStateSink((state: HighlightRuleConfigUiState): void => {
      this.applyState(state);
    });
    model.bindEffectSink((effect: ReadHighlightRuleEffect): void => {
      this.handleEffect(effect);
    });
    model.initialize(context, this.rules,
      async (next: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> => this.onSave(next));
    // 单条模式（气泡弹层）：没有列表态，进来就落到唯一那条规则的编辑态。
    if (this.singleMode) {
      const only: ReaderHighlightRule | undefined = this.rules.length > 0 ? this.rules[0] : undefined;
      if (only !== undefined) {
        this.dispatch(readHighlightRuleIntentEdit(only));
      } else {
        this.dispatch(readHighlightRuleIntentAdd());
      }
    }
  }

  aboutToDisappear(): void {
    if (this.model !== undefined) {
      this.model.dispose();
      this.model = undefined;
    }
  }

  private dispatch(intent: ReadHighlightRuleIntent): void {
    if (this.model !== undefined) {
      this.model.onIntent(intent);
    }
  }

  /** 编辑态键：新建 / 编辑某条 / 都不在。容器每次发布状态都会经过这里做边沿判断。 */
  private editorKeyOf(state: HighlightRuleConfigUiState): string {
    if (state.showNewRule) {
      return 'new';
    }
    const rule: ReaderHighlightRule | undefined = state.editingRule;
    return rule === undefined ? '' : `edit:${rule.id}`;
  }

  private applyState(state: HighlightRuleConfigUiState): void {
    const previousKey: string = this.editorKeyValue;
    const nextKey: string = this.editorKeyOf(state);
    this.uiState = state;
    this.editorKeyValue = nextKey;
    if (nextKey === previousKey) {
      return;
    }
    if (state.showNewRule) {
      this.startCreate();
      return;
    }
    if (state.editingRule !== undefined) {
      this.startEdit(state.editingRule);
      return;
    }
    // 单条模式：容器保存后清掉编辑态，整块气泡面板一起收起（上游气泡弹层的行为）。
    if (this.singleMode && previousKey.length > 0) {
      this.onDismiss();
    }
  }

  private handleEffect(effect: ReadHighlightRuleEffect): void {
    switch (effect.kind) {
      case 'ShowToast':
        this.toast(effect.message);
        break;
      case 'OpenImportPicker':
        this.pickImportFile();
        break;
      case 'OpenExportPicker':
        this.pickExportFile();
        break;
      case 'CopyToClipboard':
        this.copyToClipboard(effect.message);
        break;
      default:
        break;
    }
  }

  private toast(message: string): void {
    if (message.length === 0) {
      return;
    }
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  /** 上游 `context.sendToClip(url)`：本地走系统剪贴板。 */
  private async copyToClipboard(text: string): Promise<void> {
    if (text.length === 0) {
      return;
    }
    try {
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      await pasteboard.getSystemPasteboard().setData(data);
      this.toast('已拷贝到剪贴板');
    } catch (_) {
      this.toast('拷贝失败');
    }
  }

  private colorInput(color: number | null | undefined): string {
    if (color === null || color === undefined) { return ''; }
    const hex = (color >>> 0).toString(16).padStart(8, '0').toUpperCase();
    return hex.substring(0, 2) === 'FF' ? `#${hex.substring(2)}` : `#${hex}`;
  }

  private startCreate(): void {
    this.editId = '';
    this.editName = '';
    this.editPattern = '';
    this.editTextColor = '';
    this.editBackgroundColor = '';
    this.editUnderlineColor = '';
    this.editUnderlineMode = 0;
    this.editUnderlineWidth = 1;
    this.editUnderlineOffset = 2;
    this.editSvgPath = '';
    this.editTargetScope = 0;
    this.editEnabled = true;
    this.editConfigNames = [];
    this.editLetterSpacingBefore = 0;
    this.editLetterSpacingAfter = 0;
    this.editLineSpacingTop = 0;
    this.editLineSpacingBottom = 0;
    this.editFontPath = '';
    this.editFontWeight = 400;
    this.editItalic = false;
    this.editFontSizeOffset = 0;
    this.editBgImage = '';
    this.editBgImageFit = 0;
    this.editBgImageScale = 1;
    this.editBgLengthOffsetLeft = 0;
    this.editBgLengthOffsetRight = 0;
    this.editBorderColor = '';
    this.editBorderWidth = 1;
    this.editBorderRadius = 4;
    this.editNpLeft = 0.1;
    this.editNpRight = 0.1;
    this.editNpTop = 0.1;
    this.editNpBottom = 0.1;
    this.editManualNineSlice = true;
    this.ninePatchVisible = false;
    this.errorMessage = '';
  }

  private startEdit(rule: ReaderHighlightRule): void {
    this.editId = rule.id;
    this.editName = rule.name;
    this.editPattern = rule.pattern;
    this.editTextColor = this.colorInput(rule.textColor);
    this.editBackgroundColor = this.colorInput(rule.bgColor);
    this.editUnderlineColor = this.colorInput(rule.underlineColor);
    this.editUnderlineMode = rule.underlineMode;
    this.editUnderlineWidth = rule.underlineWidth ?? 1;
    this.editUnderlineOffset = rule.underlineOffset ?? 2;
    this.editSvgPath = rule.underlineSvgPath ?? '';
    this.editTargetScope = rule.targetScope;
    this.editEnabled = rule.enabled;
    this.editConfigNames = configNamesOf(rule.configName);
    this.editLetterSpacingBefore = rule.letterSpacingBefore ?? 0;
    this.editLetterSpacingAfter = rule.letterSpacingAfter ?? 0;
    this.editLineSpacingTop = rule.lineSpacingTop ?? 0;
    this.editLineSpacingBottom = rule.lineSpacingBottom ?? 0;
    this.editFontPath = rule.fontPath ?? '';
    this.editFontWeight = rule.fontWeight ?? 400;
    this.editItalic = rule.isItalic === true;
    this.editFontSizeOffset = rule.fontSizeOffset ?? 0;
    this.editBgImage = rule.bgImage ?? '';
    this.editBgImageFit = rule.bgImageFit ?? 0;
    this.editBgImageScale = rule.bgImageScale ?? 1;
    this.editBgLengthOffsetLeft = rule.bgLengthOffsetLeft ?? 0;
    this.editBgLengthOffsetRight = rule.bgLengthOffsetRight ?? 0;
    this.editBorderColor = this.colorInput(rule.borderColor);
    this.editBorderWidth = rule.borderWidth ?? 1;
    this.editBorderRadius = rule.borderRadius ?? 4;
    this.editNpLeft = rule.npLeft ?? 0.1;
    this.editNpRight = rule.npRight ?? 0.1;
    this.editNpTop = rule.npTop ?? 0.1;
    this.editNpBottom = rule.npBottom ?? 0.1;
    this.editManualNineSlice = rule.manualNineSlice === true;
    this.ninePatchVisible = false;
    this.errorMessage = '';
  }

  private editorVisible(): boolean {
    return this.uiState.editingRule !== undefined || this.uiState.showNewRule;
  }

  /** 面板下滑 / 点遮罩：编辑态先退出编辑（上游 `DismissHighlightRuleEdit`），否则关整个弹层。 */
  private handleDismiss(): void {
    if (this.editorVisible()) {
      this.dispatch(readHighlightRuleIntentDismissEdit());
      return;
    }
    this.onDismiss();
  }

  /** 下划线档位，顺序对齐上游 HighlightRuleEditSheet.kt:477-493 的 7 种。 */
  private cycleUnderlineMode(): void {
    const modes: number[] = [0, 1, 2, 3, 4, 5, 6, 7];
    const index = modes.indexOf(this.editUnderlineMode);
    this.editUnderlineMode = modes[(index + 1) % modes.length] ?? 0;
  }

  private underlineLabel(): string {
    if (this.editUnderlineMode === 1) { return '实线下划线'; }
    if (this.editUnderlineMode === 2) { return '虚线下划线'; }
    if (this.editUnderlineMode === 3) { return '波浪下划线'; }
    if (this.editUnderlineMode === 4) { return '双线下划线'; }
    if (this.editUnderlineMode === 5) { return 'SVG 下划线'; }
    if (this.editUnderlineMode === 6) { return '删除线'; }
    if (this.editUnderlineMode === 7) { return '荧光下划线'; }
    return '无下划线';
  }

  private targetScopeLabel(): string {
    if (this.editTargetScope === 0) { return '全部'; }
    if (this.editTargetScope === 1) { return '仅标题'; }
    return '仅正文';
  }

  private cycleTargetScope(): void {
    this.editTargetScope = (this.editTargetScope + 1) % 3;
  }

  /** 预览卡用的示例文字：没填就用默认示例。 */
  private previewSample(): string {
    const sample = this.editSample.trim();
    return sample.length > 0 ? sample : '这是一行示例正文';
  }

  private previewTextColor(): string {
    return this.editTextColor.trim().length > 0 ? this.editTextColor.trim() : '#E5E6EB';
  }

  private previewBackgroundColor(): string {
    return this.editBackgroundColor.trim().length > 0 ? this.editBackgroundColor.trim() : Color.Transparent.toString();
  }

  /** 上游 HighlightRuleEditSheet 的 SectionTitle：整宽、居中、上下 8dp。 */
  @Builder
  private SectionTitle(label: string) {
    Text(label).fontSize(BODY_SMALL).fontColor('#9AA0B2').width('100%')
      .textAlign(TextAlign.Center).padding({ top: 8, bottom: 8 }).margin({ bottom: 4 })
  }

  /** 数值步进行：点整行的 −/＋ 改值，用于命中排版四间距与字号偏移。 */
  @Builder
  private StepperRow(label: string, value: string, onDelta: (delta: number) => void) {
    Row() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
      Text('−').fontSize(TITLE_MEDIUM).fontColor('#B9C6FF').padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(10).onClick(() => onDelta(-1))
      Text(value).fontSize(LABEL_MEDIUM).fontColor('#E5E6EB').width(64).textAlign(TextAlign.Center)
      Text('＋').fontSize(TITLE_MEDIUM).fontColor('#B9C6FF').padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(10).onClick(() => onDelta(1))
    }.width('100%').margin({ bottom: 8 })
  }

  /** 小数滑条行：对齐上游 HighlightRuleEditSheet.kt:508-521 的 TinySliderSettingItem（0.1 步进、一位小数 dp）。 */
  @Builder
  private DecimalSliderRow(label: string, value: number, minValue: number, maxValue: number,
    onValue: (next: number) => void) {
    Column() {
      Row() {
        Text(label).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
        Text(value.toFixed(1) + ' dp').fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
      }.width('100%')
      Slider({ value: value, min: minValue, max: maxValue, step: 0.1, style: SliderStyle.OutSet })
        .width('100%')
        .selectedColor('#B9C6FF')
        .trackColor(this.themeColorSurfaceElevated)
        .onChange((next: number, mode: SliderChangeMode) => {
          if (mode === SliderChangeMode.Moving || mode === SliderChangeMode.Click ||
            mode === SliderChangeMode.End) {
            // 上游 onValueChange = { (it * 10).toInt() / 10f }：截断到一位小数
            const clamped = Math.max(minValue, Math.min(maxValue, next));
            onValue(Math.trunc(clamped * 10) / 10);
          }
        })
    }.width('100%').alignItems(HorizontalAlign.Start).margin({ bottom: 10 })
  }

  /** 多档切换行：点右侧按钮循环档位（对齐上游下拉/分段）。 */
  @Builder
  private CycleRow(label: string, value: string, onCycle: () => void) {
    Row() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
      Text(value).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12).onClick(() => onCycle())
    }.width('100%').margin({ bottom: 8 })
  }

  /** 开关行。 */
  @Builder
  private ToggleRow(label: string, checked: boolean, onToggle: (next: boolean) => void) {
    Row() {
      Text(label).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
      UiSwitchControl({
        checked: checked,
        interactive: false,
        onChange: (isOn: boolean) => onToggle(isOn)
      })
    }.width('100%').margin({ bottom: 8 })
      .onClick(() => onToggle(!checked))
  }

  private imageFitLabel(): string {
    if (this.editBgImageFit === 1) { return '拉伸铺满'; }
    if (this.editBgImageFit === 2) { return '平铺'; }
    if (this.editBgImageFit === 3) { return '九宫格'; }
    return '默认';
  }

  private cycleImageFit(): void {
    this.editBgImageFit = (this.editBgImageFit + 1) % 4;
  }

  private weightLabel(): string {
    if (this.editFontWeight === 300) { return '细体'; }
    if (this.editFontWeight === 500) { return '中等'; }
    if (this.editFontWeight === 700) { return '粗体'; }
    if (this.editFontWeight === 900) { return '特粗'; }
    return Strings.get('read_aloud_settings_general_tab');
  }

  private cycleWeight(): void {
    const weights: number[] = [300, 400, 500, 700, 900];
    const index = weights.indexOf(this.editFontWeight);
    this.editFontWeight = weights[(index + 1) % weights.length] ?? 400;
  }

  /** 选一张本地图片当文字背景图；复制进沙箱，避免文档选择器的临时授权失效。 */
  private async pickBackgroundImage(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) { return; }
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['图片|.png,.jpg,.jpeg,.webp,.svg'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris.length > 0 ? uris[0] : undefined;
      if (uri === undefined || uri.length === 0) { return; }
      const folder = context.filesDir + '/reader-bg-images';
      if (!fileIo.accessSync(folder)) { fileIo.mkdirSync(folder, true); }
      const dot = uri.lastIndexOf('.');
      const extension = dot >= 0 ? uri.substring(dot).toLowerCase() : '.png';
      const target = folder + '/bg-' + Date.now().toString(36) + extension;
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const destination = fileIo.openSync(target, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
      fileIo.copyFileSync(source.fd, destination.fd);
      fileIo.closeSync(source);
      fileIo.closeSync(destination);
      this.editBgImage = target;
    } catch (_) {
      this.errorMessage = '没有选到图片，或图片无法读取';
    }
  }

  /** 选一个本地字体文件给这条规则用。 */
  private async pickRuleFont(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      if (context === undefined) { return; }
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['字体|.ttf,.otf,.ttc'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris.length > 0 ? uris[0] : undefined;
      if (uri === undefined || uri.length === 0) { return; }
      const folder = context.filesDir + '/reader-rule-fonts';
      if (!fileIo.accessSync(folder)) { fileIo.mkdirSync(folder, true); }
      const dot = uri.lastIndexOf('.');
      const extension = dot >= 0 ? uri.substring(dot).toLowerCase() : '.ttf';
      const target = folder + '/font-' + Date.now().toString(36) + extension;
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const destination = fileIo.openSync(target, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
      fileIo.copyFileSync(source.fd, destination.fd);
      fileIo.closeSync(source);
      fileIo.closeSync(destination);
      this.editFontPath = target;
    } catch (_) {
      this.errorMessage = '没有选到字体，或字体无法读取';
    }
  }

  private fontDisplayName(): string {
    const path = this.editFontPath;
    if (path.length === 0) { return '未选择'; }
    const slash = path.lastIndexOf('/');
    return slash >= 0 ? path.substring(slash + 1) : path;
  }

  /** 预览卡的下划线装饰：只映射系统支持的线型。 */
  private previewDecorationType(): TextDecorationType {
    if (this.editUnderlineMode === 2) { return TextDecorationType.Underline; }
    if (this.editUnderlineMode === 6) { return TextDecorationType.LineThrough; }
    if (this.editUnderlineMode === 0) { return TextDecorationType.None; }
    return TextDecorationType.Underline;
  }

  /**
   * 保存当前表单（上游 `HighlightRuleEditSheet` 右上 Done 钮）。
   *
   * 只做本地校验并把整条规则交给容器（`SaveHighlightRule`）；落库、刷新列表、
   * 关闭编辑态都由容器负责。
   */
  private saveRule(): void {
    const name = this.editName.trim();
    const pattern = this.editPattern.trim();
    if (name.length === 0 || pattern.length === 0) {
      this.errorMessage = '规则名称和正则表达式不能为空';
      return;
    }
    if (!ReaderHighlightRuleEngine.isSupported(pattern)) {
      this.errorMessage = '该正则超出 HOS RegExp 安全兼容范围或语法不兼容';
      return;
    }
    const textColor = this.editTextColor.trim().length === 0
      ? undefined : ReaderHighlightRuleEngine.colorFromCss(this.editTextColor);
    const bgColor = this.editBackgroundColor.trim().length === 0
      ? undefined : ReaderHighlightRuleEngine.colorFromCss(this.editBackgroundColor);
    const underlineColor = this.editUnderlineColor.trim().length === 0
      ? undefined : ReaderHighlightRuleEngine.colorFromCss(this.editUnderlineColor);
    const borderColor = this.editBorderColor.trim().length === 0
      ? null : ReaderHighlightRuleEngine.colorFromCss(this.editBorderColor);
    if ((this.editTextColor.trim().length > 0 && textColor === undefined) ||
      (this.editBackgroundColor.trim().length > 0 && bgColor === undefined) ||
      (this.editUnderlineColor.trim().length > 0 && underlineColor === undefined) ||
      (this.editBorderColor.trim().length > 0 && borderColor === undefined)) {
      this.errorMessage = '颜色请填写 #RRGGBB 或 #AARRGGBB';
      return;
    }
    const existing: ReaderHighlightRule | undefined =
      this.uiState.rules.find((rule: ReaderHighlightRule): boolean => rule.id === this.editId);
    const rule: ReaderHighlightRule = existing === undefined ? {
      id: `reader_highlight_${Date.now().toString()}`,
      name: name,
      pattern: pattern,
      targetScope: 2,
      enabled: true,
      position: this.uiState.rules.length,
      underlineMode: this.editUnderlineMode,
      textColor: textColor,
      bgColor: bgColor,
      underlineColor: underlineColor
    } : copyReaderHighlightRule(existing);
    rule.name = name;
    rule.pattern = pattern;
    rule.targetScope = this.editTargetScope;
    rule.enabled = this.editEnabled;
    // 批8 D 组（:923）：空列表写 null（全局），非空写 JSON 数组串。
    rule.configName = toConfigNameJson(this.editConfigNames);
    rule.textColor = textColor;
    rule.bgColor = bgColor;
    rule.underlineMode = this.editUnderlineMode;
    rule.underlineSvgPath = this.editSvgPath.trim().length > 0 ? this.editSvgPath.trim() : null;
    rule.underlineWidth = this.editUnderlineWidth;
    rule.underlineOffset = this.editUnderlineOffset;
    rule.underlineColor = underlineColor;
    // 命中排版与字体替换：上游四个 dp 间距、sp 字号偏移与字体路径
    rule.letterSpacingBefore = this.editLetterSpacingBefore;
    rule.letterSpacingAfter = this.editLetterSpacingAfter;
    rule.lineSpacingTop = this.editLineSpacingTop;
    rule.lineSpacingBottom = this.editLineSpacingBottom;
    rule.fontPath = this.editFontPath.length > 0 ? this.editFontPath : null;
    rule.fontWeight = this.editFontWeight;
    rule.isItalic = this.editItalic;
    rule.fontSizeOffset = this.editFontSizeOffset;
    // 文字背景图：图源为空就整块清掉，避免留下指向已删文件的悬空路径
    const bgImage = this.editBgImage.trim();
    rule.bgImage = bgImage.length > 0 ? bgImage : null;
    rule.bgImageFit = this.editBgImageFit;
    rule.bgImageScale = this.editBgImageScale;
    rule.bgLengthOffsetLeft = this.editBgLengthOffsetLeft;
    rule.bgLengthOffsetRight = this.editBgLengthOffsetRight;
    // borderColor 写 null 不写 undefined：仓储的 optionalInteger 绑参需要显式 null。
    rule.borderColor = borderColor ?? null;
    rule.borderWidth = this.editBorderWidth;
    rule.borderRadius = this.editBorderRadius;
    rule.npLeft = this.editNpLeft;
    rule.npRight = this.editNpRight;
    rule.npTop = this.editNpTop;
    rule.npBottom = this.editNpBottom;
    rule.manualNineSlice = this.editManualNineSlice;
    this.errorMessage = '';
    this.dispatch(readHighlightRuleIntentSave(rule));
  }

  // —— 列表行文案（对齐上游 HighlightRule.styleSummary / displayPattern / configLabel）——

  private scopeSummary(scope: number): string {
    if (scope === 1) { return '作用于标题'; }
    if (scope === 2) { return '作用于正文'; }
    return Strings.get('target_all');
  }

  private displayPattern(rule: ReaderHighlightRule): string {
    const pattern = rule.pattern.trim();
    return pattern.length > 0 ? pattern : '.*';
  }

  private rowTitle(rule: ReaderHighlightRule): string {
    const name = rule.name.trim();
    return name.length > 0 ? name : this.displayPattern(rule);
  }

  /** 上游 `HighlightRule.styleSummary()`（HighlightRule.kt:70-122）逐项照抄。 */
  private styleSummary(rule: ReaderHighlightRule): string {
    const parts: string[] = [];
    parts.push(this.scopeSummary(rule.targetScope));
    const textColor = ReaderHighlightRuleEngine.colorToCss(rule.textColor);
    if (textColor !== undefined) {
      parts.push(`字色 ${textColor}`);
    }
    const bgColor = ReaderHighlightRuleEngine.colorToCss(rule.bgColor);
    if (bgColor !== undefined) {
      parts.push(`背景色 ${bgColor}`);
    }
    const borderColor = ReaderHighlightRuleEngine.colorToCss(rule.borderColor);
    if (borderColor !== undefined) {
      parts.push(`边框 ${borderColor}`);
    }
    if (rule.underlineMode !== 0) {
      let label: string = '下划线';
      if (rule.underlineMode === 1) { label = '实线下划线'; }
      else if (rule.underlineMode === 2) { label = '虚线下划线'; }
      else if (rule.underlineMode === 3) { label = '波浪下划线'; }
      else if (rule.underlineMode === 4) { label = '双下划线'; }
      else if (rule.underlineMode === 5) { label = '自定义SVG'; }
      else if (rule.underlineMode === 6) { label = '删除线'; }
      else if (rule.underlineMode === 7) { label = '荧光'; }
      const underlineColor = ReaderHighlightRuleEngine.colorToCss(rule.underlineColor);
      parts.push(underlineColor === undefined ? label : `${label} ${underlineColor}`);
    }
    const bgImage = rule.bgImage;
    if (bgImage !== null && bgImage !== undefined && bgImage.trim().length > 0) {
      const fit = rule.bgImageFit;
      let label: string = '背景图(平铺)';
      if (fit === 1) { label = '背景图(拉伸)'; }
      else if (fit === 2) { label = '背景图(裁剪)'; }
      else if (fit === 3) { label = '背景图(九宫格)'; }
      parts.push(label);
    }
    const letterBefore = rule.letterSpacingBefore ?? 0;
    const letterAfter = rule.letterSpacingAfter ?? 0;
    if (letterBefore > 0 || letterAfter > 0) {
      parts.push(`命中字距 ${Math.trunc(letterBefore)} / ${Math.trunc(letterAfter)}dp`);
    }
    const lineTop = rule.lineSpacingTop ?? 0;
    const lineBottom = rule.lineSpacingBottom ?? 0;
    if (lineTop > 0 || lineBottom > 0) {
      parts.push(`命中行行距 ${Math.trunc(lineTop)} / ${Math.trunc(lineBottom)}dp`);
    }
    const fontPath = rule.fontPath;
    if (fontPath !== null && fontPath !== undefined && fontPath.trim().length > 0) {
      parts.push('自定义字体');
    }
    const fontSizeOffset = rule.fontSizeOffset ?? 0;
    if (fontSizeOffset !== 0) {
      parts.push(`字号${fontSizeOffset > 0 ? '+' : ''}${fontSizeOffset}`);
    }
    if (parts.length === 0) {
      parts.push('无样式');
    }
    return parts.join(' / ');
  }

  /** 上游 `configLabel`：`configName?.configNames()?.joinToString("、") ?: "全局"`。 */
  private configLabel(rule: ReaderHighlightRule): string {
    const names: string[] = configNamesOf(rule.configName);
    return names.length > 0 ? names.join('、') : '全局';
  }

  private ruleRowKey(rule: ReaderHighlightRule): string {
    // ForEach 的 key 必须覆盖影响条目外观的字段；只用 id 时切换启停后 ArkUI 会复用旧节点。
    return `${rule.id}_${rule.enabled ? 1 : 0}_${rule.position}_${rule.name}_${rule.pattern}_${rule.underlineMode}_${rule.configName ?? ''}`;
  }

  private rowIndexOf(ruleId: string): number {
    const rows: ReaderHighlightRule[] = this.uiState.rules;
    for (let index = 0; index < rows.length; index++) {
      const row = rows[index];
      if (row !== undefined && row.id === ruleId) {
        return index;
      }
    }
    return -1;
  }

  /** 拖动中的一次挪动：只发 `MoveHighlightRule`，落库由松手时的 `SaveHighlightRuleOrder` 负责。 */
  private applyDragMove(insertIndex: number): void {
    const rows: ReaderHighlightRule[] = this.uiState.rules;
    if (rows.length === 0) {
      return;
    }
    const from: number = this.rowIndexOf(this.dragRuleKey);
    if (from < 0) {
      return;
    }
    const to: number = Math.max(0, Math.min(rows.length - 1, insertIndex));
    if (to === from) {
      return;
    }
    this.dispatch(readHighlightRuleIntentMove(from, to));
  }

  @Builder
  private dragFollowPreview(rule: ReaderHighlightRule) {
    Text(this.rowTitle(rule)).fontSize(LABEL_LARGE).fontColor('#E5E6EB')
      .padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .backgroundColor(this.themeColorSurfaceTertiary).borderRadius(14)
  }

  /** 切换某个排版 chip 的勾选态（ArkTS 不追踪 Set 内部变更，故用数组重建）。 */
  private toggleConfigName(name: string): void {
    const next: string[] = [];
    if (this.editConfigNames.includes(name)) {
      for (let index = 0; index < this.editConfigNames.length; index++) {
        const item = this.editConfigNames[index];
        if (item !== name) { next.push(item); }
      }
    } else {
      for (let index = 0; index < this.editConfigNames.length; index++) {
        next.push(this.editConfigNames[index]);
      }
      next.push(name);
    }
    this.editConfigNames = next;
  }

  /** 规则信息区里的「应用排版」chip 行；空勾选=所有排版。 */
  @Builder
  private ConfigNameChips() {
    Column() {
      Text('应用排版').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').width('100%')
      Text('不选＝对所有排版生效；勾选后只在列出的排版下生效').fontSize(BODY_SMALL)
        .fontColor('#8A8D99').width('100%').margin({ bottom: 6 })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.configNames, (name: string) => {
          Text(name)
            .fontSize(LABEL_SMALL)
            .fontColor(this.editConfigNames.includes(name) ? '#1F3701' : '#C7C9D1')
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .margin({ right: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(this.editConfigNames.includes(name) ? '#B9C6FF' : this.themeColorSurfaceSecondary)
            .onClick(() => this.toggleConfigName(name))
        }, (name: string) => name)
      }
    }.width('100%').margin({ bottom: 8 }).alignItems(HorizontalAlign.Start)
  }

  /** 列表行（上游 `HighlightRuleItem`：标题 + `styleSummary · configLabel` + 开关/编辑/删除）。 */
  @Builder
  private buildRuleItem(rule: ReaderHighlightRule) {
    Row() {
      Column() {
        Text(this.rowTitle(rule)).fontSize(TITLE_MEDIUM).fontColor('#E5E6EB').maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${this.styleSummary(rule)} · ${this.configLabel(rule)}`).fontSize(LABEL_SMALL)
          .fontColor('#AEB0BA').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 4 })
        if (!ReaderHighlightRuleEngine.isSupported(rule.pattern)) {
          Text('此正则在本机不受支持').fontSize(LABEL_SMALL).fontColor(this.themeColorError)
            .margin({ top: 4 })
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        .onClick(() => this.dispatch(readHighlightRuleIntentEdit(rule)))
      Row() {
        UiSwitchControl({
          checked: rule.enabled,
          onChange: (enabled: boolean) => this.dispatch(readHighlightRuleIntentToggle(rule, enabled))
        })
        Stack() {
          AppGlyph({ name: 'edit', glyphSize: 20, tint: '#C7C9D1' })
        }.width(34).height(34).borderRadius(17).accessibilityText(Strings.get('edit'))
          .onClick(() => this.dispatch(readHighlightRuleIntentEdit(rule)))
        Stack() {
          AppGlyph({ name: 'delete', glyphSize: 20, tint: this.themeColorError })
        }.width(34).height(34).borderRadius(17).accessibilityText(Strings.get('delete'))
          .onClick(() => this.dispatch(readHighlightRuleIntentRequestDelete(rule)))
      }.alignItems(VerticalAlign.Center)
    }.width('100%').padding(12).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
      .margin({ bottom: 8 })
  }

  // —— 导入 / 导出：选择器与网络导入框（上游 FilePickerSheet + SourceInputDialog）——

  private async pickImportFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['高亮规则|.json,.txt'];
      const uris = await new picker.DocumentViewPicker(context).select(options);
      const uri = uris.length > 0 ? uris[0] : undefined;
      if (uri === undefined || uri.length === 0) {
        return;
      }
      this.dispatch(readHighlightRuleIntentImportFileSelected(uri));
    } catch (_) {
      this.toast('没有选到文件，或文件无法读取');
    }
  }

  private async pickExportFile(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = ['highlightRule.json'];
      options.fileSuffixChoices = ['高亮规则|.json'];
      const uris = await new picker.DocumentViewPicker(context).save(options);
      const uri = uris.length > 0 ? uris[0] : undefined;
      if (uri === undefined || uri.length === 0) {
        return;
      }
      this.dispatch(readHighlightRuleIntentExportToFile(uri));
    } catch (_) {
      this.toast('没有选到保存位置');
    }
  }

  /** 导入方式选择卡片（上游 `OptionCard`：图标 32 + 文案，100dp 高）。 */
  @Builder
  private OptionCard(iconName: string, label: string, action: () => void) {
    Column({ space: 8 }) {
      AppGlyph({ name: iconName as AppGlyphName, glyphSize: 32, tint: '#B9C6FF' })
      Text(label).fontSize(LABEL_MEDIUM).fontColor('#E5E6EB').maxLines(1).textAlign(TextAlign.Center)
    }.layoutWeight(1).height(100).justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      .backgroundColor(this.themeColorSurfaceSecondary).borderRadius(12).onClick(action)
  }

  private deleteRuleName(): string {
    const rule: ReaderHighlightRule | undefined = this.uiState.deleteRule;
    if (rule === undefined) {
      return '';
    }
    const name = rule.name.trim();
    return name.length > 0 ? name : rule.pattern;
  }

  private sheetTitle(): string {
    if (this.singleMode) {
      return Strings.get('cast_bubble_menu');
    }
    if (this.uiState.showNewRule) {
      return Strings.get('new_rule');
    }
    if (this.uiState.editingRule !== undefined) {
      return '编辑规则';
    }
    return Strings.get('highlight_rule_config');
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 上游 AppModalBottomSheet：scrim 平台默认、圆角 28、抓手恒画（AppModalBottomSheet.kt:150）。
      ReaderSheetShell({
        scrimColor: '#52000000',
        panelColor: this.themeAppBackground.length > 0 ? '#00000000' : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated),
        panelHeight: '80%',
        onDismiss: () => this.handleDismiss()
      }) {
        Column() {
          Row() {
            Text(this.sheetTitle())
              .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB').layoutWeight(1)
            if (this.editorVisible()) {
              // 上游 HighlightRuleEditSheet 的 endAction：Done 图标钮，点它保存。
              Stack() {
                AppGlyph({ name: 'profileCheck', glyphSize: 22, tint: '#B9C6FF' })
              }.width(36).height(36).borderRadius(18).accessibilityText(Strings.get('save'))
                .onClick(() => this.saveRule())
            } else if (!this.singleMode) {
              // 上游 HighlightRuleConfigSheet：startAction=Add、endAction=MoreVert（四项菜单）。
              Stack() {
                AppGlyph({ name: 'add', glyphSize: 22, tint: '#C7C9D1' })
              }.width(36).height(36).borderRadius(18).accessibilityText(Strings.get('add'))
                .onClick(() => this.dispatch(readHighlightRuleIntentAdd()))
              Stack() {
                AppGlyph({ name: 'more', glyphSize: 20, tint: '#C7C9D1' })
              }.width(36).height(36).borderRadius(18).accessibilityText(Strings.get('more_menu'))
                .bindMenu([
                  {
                    value: Strings.get('highlight_rule_presets'),
                    action: () => { this.dispatch(readHighlightRuleIntentShowPresets()); }
                  },
                  {
                    value: '导入',
                    action: () => { this.ioSheetVisible = true; }
                  },
                  {
                    value: '导出',
                    action: () => { this.dispatch(readHighlightRuleIntentExport()); }
                  },
                  {
                    value: Strings.get('copy_url'),
                    action: () => { this.dispatch(readHighlightRuleIntentExportAsUrl()); }
                  }
                ])
            }
          }.width('100%').padding({ bottom: 12 })

          if (!this.editorVisible()) {
            Text('仅匹配当前章节正文全局规则；不修改原文或划线笔记。')
              .fontSize(BODY_SMALL).fontColor('#AEB0BA').width('100%').margin({ bottom: 6 })
            if (this.chapterLength > ReaderHighlightRuleEngine.maximumChapterCharacters) {
              Text('当前章节超过 150000 个 UTF-16 字符，出于防卡顿保护，本章暂不执行正则。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
            }
            if (this.uiState.rules.length > ReaderHighlightRuleEngine.maximumRuleCount) {
              Text('规则数超过 64 条，本次阅读暂不执行正则。')
                .fontSize(LABEL_SMALL).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
            }
            if (this.uiState.rules.length === 0) {
              Column() {
                Text('还没有阅读高亮规则').fontSize(LABEL_MEDIUM).fontColor('#E5E6EB')
                Text('添加规则后，命中内容会在正文中即时套用样式。')
                  .fontSize(BODY_SMALL).fontColor('#AEB0BA').margin({ top: 6 })
              }.width('100%').padding({ top: 26, bottom: 26 }).alignItems(HorizontalAlign.Center)
            } else {
              List({ space: 0, scroller: this.listScroller }) {
                ForEach(this.uiState.rules, (rule: ReaderHighlightRule) => {
                  ListItem() {
                    this.buildRuleItem(rule)
                  }
                }, (rule: ReaderHighlightRule) => this.ruleRowKey(rule))
              }
              .width('100%').layoutWeight(1)
              .scrollBar(BarState.Off)
              .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: false })
              .editMode(true)
              .onItemDragStart((_event: ItemDragInfo, itemIndex: number) => {
                const rows: ReaderHighlightRule[] = this.uiState.rules;
                const rule: ReaderHighlightRule | undefined = rows[itemIndex];
                if (rule === undefined) {
                  return undefined;
                }
                this.dragRuleKey = rule.id;
                return this.dragFollowPreview(rule);
              })
              .onItemDragMove((_event: ItemDragInfo, _itemIndex: number, insertIndex: number) => {
                this.applyDragMove(insertIndex);
              })
              .onItemDrop((_event: ItemDragInfo, _itemIndex: number, insertIndex: number, isSuccess: boolean) => {
                this.dragRuleKey = '';
                if (isSuccess) {
                  this.applyDragMove(insertIndex);
                  this.dispatch(readHighlightRuleIntentSaveOrder());
                }
              })
            }
          } else {
            Scroll() {
              Column() {
                // 分区 1：规则信息（上游 HighlightRuleEditSheet.kt:363-418）
                if (this.showRuleInfo) {
                  this.SectionTitle(Strings.get('rule_info'))
                  Text(Strings.get('rule_name')).fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                  TextInput({ text: this.editName, placeholder: '例如：对话高亮' })
                    .onChange((value: string) => this.editName = value)
                    .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 12 })
                  Text('HOS 正则表达式').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                  TextInput({ text: this.editPattern, placeholder: '输入正文匹配正则' })
                    .onChange((value: string) => this.editPattern = value)
                    .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 6 })
                  Text('使用 HOS RegExp 子集；最长 256 字符，拒绝常见高回溯结构；没有硬超时。')
                    .fontSize(LABEL_SMALL).fontColor('#AEB0BA').width('100%').margin({ bottom: 12 })
                  Row() {
                    Text(Strings.get('target_scope')).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                    Text(this.targetScopeLabel()).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
                      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
                      .onClick(() => this.cycleTargetScope())
                  }.width('100%').margin({ bottom: 10 })
                  Row() {
                    Text('启用').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                    UiSwitchControl({
                      checked: this.editEnabled,
                      interactive: false,
                      onChange: (isOn: boolean) => this.editEnabled = isOn
                    })
                  }.width('100%').margin({ bottom: 4 })
                    .onClick(() => this.editEnabled = !this.editEnabled)

                  // 批8 D 组（:923）：应用排版 chip（空 = 全局）
                  this.ConfigNameChips()
                }

                // 分区 2：样式设置（上游 :422-673，本地只取渲染支持的色/线型）
                this.SectionTitle(Strings.get('style_settings'))
                Text('字色（可空）').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                TextInput({ text: this.editTextColor, placeholder: '#RRGGBB 或 #AARRGGBB' })
                  .onChange((value: string) => this.editTextColor = value)
                  .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 12 })
                Text('背景色（可空）').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                TextInput({ text: this.editBackgroundColor, placeholder: '#RRGGBB 或 #AARRGGBB' })
                  .onChange((value: string) => this.editBackgroundColor = value)
                  .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 12 })
                Text('边框色（可空，留白不描边）').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                TextInput({ text: this.editBorderColor, placeholder: '#RRGGBB 或 #AARRGGBB' })
                  .onChange((value: string) => this.editBorderColor = value)
                  .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 12 })
                this.StepperRow('边框粗细 ' + this.editBorderWidth + ' dp',
                  '' + this.editBorderWidth, (delta: number) => {
                    this.editBorderWidth = Math.min(20, Math.max(0, this.editBorderWidth + delta));
                  })
                this.StepperRow('边框圆角 ' + this.editBorderRadius + ' dp',
                  '' + this.editBorderRadius, (delta: number) => {
                    this.editBorderRadius = Math.min(40, Math.max(0, this.editBorderRadius + delta));
                  })
                Row() {
                  Text(Strings.get('underline_style')).fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                  Text(this.underlineLabel()).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
                    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
                    .onClick(() => this.cycleUnderlineMode())
                }.width('100%').margin({ bottom: 10 })
                // 上游 HighlightRuleEditSheet.kt:508-521：下划线粗细 0.1..10 dp、偏移 0..20 dp
                this.DecimalSliderRow('下划线粗细', this.editUnderlineWidth, 0.1, 10,
                  (next: number) => { this.editUnderlineWidth = next; })
                this.DecimalSliderRow(Strings.get('underline_offset'), this.editUnderlineOffset, 0, 20,
                  (next: number) => { this.editUnderlineOffset = next; })
                Text('SVG 路径（mode 5 自定义下划线，可空）').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                TextInput({ text: this.editSvgPath, placeholder: '例如 M0 0 L100 0 L100 20 L0 20 Z' })
                  .onChange((value: string) => this.editSvgPath = value)
                  .fontSize(TITLE_SMALL).margin({ top: 6, bottom: 12 })
                Text('线条颜色（可空）').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
                TextInput({ text: this.editUnderlineColor, placeholder: '#RRGGBB 或 #AARRGGBB' })
                  .onChange((value: string) => this.editUnderlineColor = value)
                  .fontSize(LABEL_LARGE).margin({ top: 6, bottom: 12 })

                // 分区 3：预览效果（上游 :796-813）
                this.SectionTitle(Strings.get('preview_effect'))
                TextInput({ text: this.editSample, placeholder: '输入示例文字' })
                  .onChange((value: string) => this.editSample = value)
                  .fontSize(LABEL_LARGE).margin({ bottom: 8 })
                Row() {
                  Text(this.previewSample())
                    .fontSize(TITLE_MEDIUM).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
                    .fontColor(this.previewTextColor())
                    .backgroundColor(this.previewBackgroundColor())
                    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                    .borderRadius(6)
                    .decoration({
                      type: this.previewDecorationType(),
                      color: this.editUnderlineColor.trim().length > 0 ? this.editUnderlineColor.trim() : '#B9C6FF'
                    })
                }.width('100%').height(72).alignItems(VerticalAlign.Center)
                  .padding(10).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(16)
                  .margin({ bottom: 12 })

                // 分区 4：命中排版（上游 :676-726 四个间距滑杆，dp 口径）
                this.SectionTitle(Strings.get('highlight_match_typography'))
                this.StepperRow('字前距 ' + this.editLetterSpacingBefore.toFixed(1) + ' dp',
                  this.editLetterSpacingBefore.toFixed(1), (delta: number) => {
                    this.editLetterSpacingBefore =
                      Math.min(40, Math.max(0, this.editLetterSpacingBefore + delta * 0.5));
                  })
                this.StepperRow('字后距 ' + this.editLetterSpacingAfter.toFixed(1) + ' dp',
                  this.editLetterSpacingAfter.toFixed(1), (delta: number) => {
                    this.editLetterSpacingAfter =
                      Math.min(40, Math.max(0, this.editLetterSpacingAfter + delta * 0.5));
                  })
                this.StepperRow('行上距 ' + this.editLineSpacingTop.toFixed(1) + ' dp',
                  this.editLineSpacingTop.toFixed(1), (delta: number) => {
                    this.editLineSpacingTop =
                      Math.min(40, Math.max(0, this.editLineSpacingTop + delta * 0.5));
                  })
                this.StepperRow('行下距 ' + this.editLineSpacingBottom.toFixed(1) + ' dp',
                  this.editLineSpacingBottom.toFixed(1), (delta: number) => {
                    this.editLineSpacingBottom =
                      Math.min(40, Math.max(0, this.editLineSpacingBottom + delta * 0.5));
                  })

                // 分区 5：字体替换（上游 :781-793 自定义字体开关 + 选择行）
                this.SectionTitle('字体替换')
                Row() {
                  Text('自定义字体').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                  Text(this.fontDisplayName()).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
                    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
                    .onClick(() => this.pickRuleFont())
                }.width('100%').margin({ bottom: 6 })
                if (this.editFontPath.length > 0) {
                  Text('清除自定义字体').fontSize(BODY_SMALL).fontColor(this.themeColorError).width('100%')
                    .padding({ top: 4, bottom: 8 })
                    .onClick(() => this.editFontPath = '')
                }
                this.CycleRow('字重 ' + this.weightLabel(), this.weightLabel(),
                  () => this.cycleWeight())
                this.ToggleRow(Strings.get('read_config_italic'), this.editItalic, (next: boolean) => this.editItalic = next)
                this.StepperRow('字号偏移 ' + this.editFontSizeOffset + ' sp',
                  '' + this.editFontSizeOffset, (delta: number) => {
                    this.editFontSizeOffset = Math.min(10, Math.max(-10, this.editFontSizeOffset + delta));
                  })

                // 分区 6：文字背景图与九宫格（上游 :551-673、:1207-1444）
                this.SectionTitle('文字背景图')
                Row() {
                  Text('背景图').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                  Text(this.editBgImage.length > 0 ? '已选择' : '未选择').fontSize(LABEL_MEDIUM)
                    .fontColor('#B9C6FF').padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12)
                    .onClick(() => this.pickBackgroundImage())
                }.width('100%').margin({ bottom: 6 })
                if (this.editBgImage.length > 0) {
                  Text('清除背景图').fontSize(BODY_SMALL).fontColor(this.themeColorError).width('100%')
                    .padding({ top: 4, bottom: 8 })
                    .onClick(() => this.editBgImage = '')
                }
                this.CycleRow('填充方式 ' + this.imageFitLabel(), this.imageFitLabel(),
                  () => this.cycleImageFit())
                this.StepperRow('缩放 ' + this.editBgImageScale.toFixed(1) + ' 倍',
                  this.editBgImageScale.toFixed(1), (delta: number) => {
                    this.editBgImageScale =
                      Math.min(5, Math.max(0.1, this.editBgImageScale + delta * 0.1));
                  })
                this.StepperRow('左伸出 ' + this.editBgLengthOffsetLeft + ' dp',
                  '' + this.editBgLengthOffsetLeft, (delta: number) => {
                    this.editBgLengthOffsetLeft =
                      Math.min(40, Math.max(-40, this.editBgLengthOffsetLeft + delta));
                  })
                this.StepperRow('右伸出 ' + this.editBgLengthOffsetRight + ' dp',
                  '' + this.editBgLengthOffsetRight, (delta: number) => {
                    this.editBgLengthOffsetRight =
                      Math.min(40, Math.max(-40, this.editBgLengthOffsetRight + delta));
                  })
                if (this.editBgImageFit === 3) {
                  this.ToggleRow('手动切图（关闭则按图片自动识别边框）',
                    this.editManualNineSlice, (next: boolean) => this.editManualNineSlice = next)
                  Row() {
                    Text(this.editManualNineSlice ? '四条切线按下面数值拉伸' : '四条切线按图片自动识别')
                      .fontSize(LABEL_SMALL).fontColor('#AEB0BA').layoutWeight(1)
                    Text('切图').fontSize(BODY_SMALL).fontColor('#B9C6FF')
                      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                      .backgroundColor(this.themeColorSurfaceElevated).borderRadius(10)
                      .onClick(() => this.ninePatchVisible = !this.ninePatchVisible)
                  }.width('100%').margin({ bottom: 8 })
                  if (this.ninePatchVisible) {
                    this.StepperRow('左 ' + (this.editNpLeft * 100).toFixed(0) + '%',
                      (this.editNpLeft * 100).toFixed(0), (delta: number) => {
                        this.editNpLeft = Math.min(0.9, Math.max(0, this.editNpLeft + delta * 0.01));
                        this.editManualNineSlice = true;
                      })
                    this.StepperRow('右 ' + (this.editNpRight * 100).toFixed(0) + '%',
                      (this.editNpRight * 100).toFixed(0), (delta: number) => {
                        this.editNpRight = Math.min(0.9, Math.max(0, this.editNpRight + delta * 0.01));
                        this.editManualNineSlice = true;
                      })
                    this.StepperRow('上 ' + (this.editNpTop * 100).toFixed(0) + '%',
                      (this.editNpTop * 100).toFixed(0), (delta: number) => {
                        this.editNpTop = Math.min(0.9, Math.max(0, this.editNpTop + delta * 0.01));
                        this.editManualNineSlice = true;
                      })
                    this.StepperRow('下 ' + (this.editNpBottom * 100).toFixed(0) + '%',
                      (this.editNpBottom * 100).toFixed(0), (delta: number) => {
                        this.editNpBottom = Math.min(0.9, Math.max(0, this.editNpBottom + delta * 0.01));
                        this.editManualNineSlice = true;
                      })
                  }
                }
              }.width('100%')
            }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
          }
          if (this.errorMessage.length > 0) {
            Text(this.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError)
              .width('100%').margin({ top: 8 })
          }
        }
        .width('100%').padding(18)
      }

      // 删除确认（上游 HighlightRuleConfigSheet.kt:247-258 的 AppAlertDialog）
      if (this.uiState.deleteRule !== undefined) {
        Stack() {
          Column().width('100%').height('100%').backgroundColor('#52000000')
          .accessibilityLevel('no')
            .onClick(() => this.dispatch(readHighlightRuleIntentDismissDelete()))
          AppAlertDialog({
            title: '删除',
            text: `确定要删除吗？ "${this.deleteRuleName()}"?`,
            confirmText: Strings.get('dialog_confirm'),
            dismissText: '取消',
            onConfirm: () => this.dispatch(readHighlightRuleIntentConfirmDelete()),
            onDismiss: () => this.dispatch(readHighlightRuleIntentDismissDelete())
          })
        }.width('100%').height('100%').zIndex(2)
      }

      // 批量导入 / 预设（上游 BatchImportDialog；面板自带标题与导入钮）
      if (this.uiState.importState.kind !== 'Idle') {
        Stack() {
          Column().width('100%').height('100%').backgroundColor('#52000000')
            .onClick(() => this.dispatch(readHighlightRuleIntentCancelImport()))
          Column() {
            HighlightRuleImportPanel({
              title: this.uiState.presetImport ? '预设规则' : Strings.get('highlight_rule_config'),
              state: this.uiState.importState,
              onToggleItem: (index: number) => this.dispatch(readHighlightRuleIntentToggleImportSelection(index)),
              onToggleAll: (selected: boolean) => this.dispatch(readHighlightRuleIntentToggleImportAll(selected)),
              onConfirm: () => this.dispatch(readHighlightRuleIntentSaveImported()),
              onDismiss: () => this.dispatch(readHighlightRuleIntentCancelImport())
            })
          }
          .width('92%').height('80%').borderRadius(20)
          .backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent :
            (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
        }.width('100%').height('100%').zIndex(3)
      }

      // 导入方式选择（上游 FilePickerSheet：系统文件选择器 / 输入URL 两张卡片）
      if (this.ioSheetVisible) {
        Column() {
          Column().layoutWeight(1).width('100%')
            .onClick(() => { this.ioSheetVisible = false; })
          Column() {
            Text(Strings.get('highlight_rule_config')).fontSize(TITLE_MEDIUM).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
              .width('100%').margin({ bottom: 12 })
            Row({ space: 12 }) {
              this.OptionCard('profileSave', Strings.get('sys_file_picker'), () => {
                this.ioSheetVisible = false;
                this.dispatch(readHighlightRuleIntentOpenImportPicker());
              })
              this.OptionCard('edit', Strings.get('manual_input'), () => {
                this.ioSheetVisible = false;
                this.sourceDialogVisible = true;
              })
            }.width('100%').alignItems(VerticalAlign.Top)
            Column().height(24)
          }.width('100%').padding({ left: 18, right: 18, top: 16 })
            .backgroundColor(this.themeAppBackground.length > 0 ? '#00000000' :
              (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
            .borderRadius({ topLeft: 28, topRight: 28 })
        }.width('100%').height('100%').backgroundColor('#52000000').zIndex(4)
      }

      // 网络导入（上游 SourceInputDialog：空输入不回调）
      if (this.sourceDialogVisible) {
        Stack() {
          Column().width('100%').height('100%').backgroundColor('#52000000')
            .onClick(() => { this.sourceDialogVisible = false; })
            .accessibilityLevel('no')
          AppAlertDialog({
            title: '网络导入',
            text: '',
            confirmText: '确认',
            dismissText: '取消',
            onConfirm: () => {
              const text: string = this.draftSource.trim();
              if (text.length === 0) {
                return;
              }
              this.sourceDialogVisible = false;
              this.dispatch(readHighlightRuleIntentImportSource(text));
            },
            onDismiss: () => { this.sourceDialogVisible = false; }
          }) {
            DialogTextInput({
              initialText: this.draftSource,
              placeholder: Strings.get('input_url_or_json_hint'),
              maxLines: 5,
              onValueChange: (value: string) => { this.draftSource = value; }
            })
          }
        }.width('100%').height('100%').zIndex(5)
      }
    }
    .width('100%').height('100%').zIndex(1200)
  }
}
