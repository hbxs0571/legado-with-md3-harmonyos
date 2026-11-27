import { UiSwitchControl } from '../components/UiSwitchControl';
import { fileIo, picker } from '@kit.CoreFileKit';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRuleEngine, configNamesOf, toConfigNameJson } from '../data/ReaderHighlightRuleEngine';
import { ReaderHighlightRulePresets } from '../data/ReaderHighlightRulePresets';
import { ReaderSheetShell } from '../components/ReaderSheetShell';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_SMALL, TITLE_LARGE, TITLE_MEDIUM, TITLE_SMALL } from '../components/typography/TypographyTokens';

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
  @State draftRules: ReaderHighlightRule[] = [];
  @State editorVisible: boolean = false;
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
  @State pendingDeleteId: string = '';
  @State saving: boolean = false;
  @State presetVisible: boolean = false;
  /** 预设面板里已勾选的规则 id；用数组是因为 ArkTS 的 @State 不追踪 Set/Map 的内部变更。 */
  @State presetSelectedIds: string[] = [];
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
  onDismiss: () => void = () => {};
  onSave: (rules: ReaderHighlightRule[]) => Promise<ReaderHighlightRule[]> =
    async (rules: ReaderHighlightRule[]): Promise<ReaderHighlightRule[]> => rules;

  private copyRule(rule: ReaderHighlightRule): ReaderHighlightRule {
    return {
      id: rule.id, name: rule.name, pattern: rule.pattern, sampleText: rule.sampleText,
      targetScope: rule.targetScope, enabled: rule.enabled, position: rule.position,
      textColor: rule.textColor, bgColor: rule.bgColor, underlineMode: rule.underlineMode,
      underlineColor: rule.underlineColor, underlineWidth: rule.underlineWidth,
      underlineOffset: rule.underlineOffset, underlineSvgPath: rule.underlineSvgPath,
      bgImage: rule.bgImage, bgImageFit: rule.bgImageFit, bgImageScale: rule.bgImageScale,
      configName: rule.configName, fontPath: rule.fontPath, fontWeight: rule.fontWeight,
      isItalic: rule.isItalic, fontSizeOffset: rule.fontSizeOffset, npLeft: rule.npLeft,
      npRight: rule.npRight, npTop: rule.npTop, npBottom: rule.npBottom,
      manualNineSlice: rule.manualNineSlice, letterSpacingBefore: rule.letterSpacingBefore,
      letterSpacingAfter: rule.letterSpacingAfter, lineSpacingTop: rule.lineSpacingTop,
      lineSpacingBottom: rule.lineSpacingBottom, bgLengthOffsetLeft: rule.bgLengthOffsetLeft,
      bgLengthOffsetRight: rule.bgLengthOffsetRight, borderColor: rule.borderColor,
      borderWidth: rule.borderWidth, borderRadius: rule.borderRadius
    };
  }

  aboutToAppear(): void {
    this.draftRules = this.rules.map((rule: ReaderHighlightRule) => this.copyRule(rule));
    // 单条模式（气泡弹层）：没有列表态，进来就落到唯一那条规则的编辑态。
    if (this.singleMode) {
      const only = this.draftRules.length > 0 ? this.draftRules[0] : undefined;
      if (only !== undefined) {
        this.startEdit(only);
      } else {
        this.startCreate();
      }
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
    this.errorMessage = '';
    this.editorVisible = true;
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
    this.errorMessage = '';
    this.editorVisible = true;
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
    return '常规';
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

  private async commit(next: ReaderHighlightRule[]): Promise<void> {
    if (this.saving) { return; }
    const previous = this.draftRules.map((rule: ReaderHighlightRule) => this.copyRule(rule));
    this.draftRules = next.map((rule: ReaderHighlightRule) => this.copyRule(rule));
    this.saving = true;
    this.errorMessage = '';
    try {
      this.draftRules = await this.onSave(next);
    } catch (_) {
      this.draftRules = previous;
      this.errorMessage = '保存失败，请重试';
    }
    this.saving = false;
  }

  private async saveRule(): Promise<void> {
    if (this.saving) { return; }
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
    const existing = this.draftRules.find((rule: ReaderHighlightRule) => rule.id === this.editId);
    const rule: ReaderHighlightRule = existing === undefined ? {
      id: `reader_highlight_${Date.now().toString()}`,
      name: name,
      pattern: pattern,
      targetScope: 2,
      enabled: true,
      position: this.draftRules.length,
      underlineMode: this.editUnderlineMode,
      textColor: textColor,
      bgColor: bgColor,
      underlineColor: underlineColor
    } : this.copyRule(existing);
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
    const next = this.editId.length > 0
      ? this.draftRules.map((item: ReaderHighlightRule) => item.id === rule.id ? rule : item)
      : [...this.draftRules, rule];
    await this.commit(next);
    if (this.errorMessage.length === 0) { this.editorVisible = false; }
  }

  private async setEnabled(id: string, enabled: boolean): Promise<void> {
    if (this.saving) { return; }
    const next = this.draftRules.map((rule: ReaderHighlightRule) => {
      const copy = this.copyRule(rule);
      if (copy.id === id) { copy.enabled = enabled; }
      return copy;
    });
    await this.commit(next);
  }

  private async moveRule(id: string, direction: number): Promise<void> {
    if (this.saving) { return; }
    const from = this.draftRules.findIndex((rule: ReaderHighlightRule) => rule.id === id);
    const to = from + direction;
    if (from < 0 || to < 0 || to >= this.draftRules.length) { return; }
    const next = [...this.draftRules];
    const moved = next.splice(from, 1)[0];
    if (moved === undefined) { return; }
    next.splice(to, 0, moved);
    await this.commit(next);
  }

  private async confirmDelete(): Promise<void> {
    if (this.saving) { return; }
    const id = this.pendingDeleteId;
    if (id.length === 0) { return; }
    await this.commit(this.draftRules.filter((rule: ReaderHighlightRule) => rule.id !== id));
    if (this.errorMessage.length === 0) { this.pendingDeleteId = ''; }
  }

  // ForEach 的 key 必须覆盖会影响条目外观的字段；只用 id 时切换启停后 ArkUI 会复用旧节点，
  // 导致存储已改而条目仍显示「已启用」。与替换净化列表页 ruleRowKey 同一思路。
  private ruleItemKey(rule: ReaderHighlightRule): string {
    return `${rule.id}_${rule.enabled ? 1 : 0}_${rule.position}_${rule.name}_${rule.pattern}_${rule.underlineMode}`;
  }

  /**
   * 打开预设面板。默认勾选口径与上游一致：只勾「本地缺失」的预设，
   * 已存在同 id 的标为「已有」且不勾，避免把用户改过样式的旧规则悄悄覆盖掉。
   * 标题作用域的预设本地引擎不执行，默认不勾并在条目上如实标注。
   */
  private openPresets(): void {
    const existingIds: string[] = this.draftRules.map((rule: ReaderHighlightRule) => rule.id);
    const selected: string[] = [];
    const presets = ReaderHighlightRulePresets.rules();
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset === undefined) { continue; }
      if (existingIds.includes(preset.id)) { continue; }
      // 本地只跑正文规则，标题预设勾了也不会生效，默认不勾。
      if (preset.targetScope !== ReaderHighlightRulePresets.targetContent) { continue; }
      selected.push(preset.id);
    }
    this.presetSelectedIds = selected;
    this.errorMessage = '';
    this.presetVisible = true;
  }

  private presetStatus(preset: ReaderHighlightRule): string {
    if (this.draftRules.some((rule: ReaderHighlightRule) => rule.id === preset.id)) { return '已有'; }
    if (!ReaderHighlightRuleEngine.isSupported(preset.pattern)) { return '此正则在本机不受支持'; }
    return '可添加';
  }

  private isPresetSelectable(preset: ReaderHighlightRule): boolean {
    if (this.draftRules.some((rule: ReaderHighlightRule) => rule.id === preset.id)) { return false; }
    return ReaderHighlightRuleEngine.isSupported(preset.pattern);
  }

  private togglePresetSelection(id: string): void {
    if (this.presetSelectedIds.includes(id)) {
      this.presetSelectedIds = this.presetSelectedIds.filter((item: string) => item !== id);
    } else {
      this.presetSelectedIds = [...this.presetSelectedIds, id];
    }
  }

  /** 把勾选的预设追加到规则末尾；已有同 id 的直接跳过，绝不覆盖用户改过的样式。 */
  private async applyPresets(): Promise<void> {
    if (this.saving) { return; }
    if (this.presetSelectedIds.length === 0) {
      this.errorMessage = '请先勾选要添加的预设规则';
      return;
    }
    const existingIds: string[] = this.draftRules.map((rule: ReaderHighlightRule) => rule.id);
    const next = this.draftRules.map((rule: ReaderHighlightRule) => this.copyRule(rule));
    let added = 0;
    const presets = ReaderHighlightRulePresets.rules();
    for (let index = 0; index < presets.length; index++) {
      const preset = presets[index];
      if (preset === undefined || !this.presetSelectedIds.includes(preset.id)) { continue; }
      if (existingIds.includes(preset.id)) { continue; }
      const rule = this.copyRule(preset);
      rule.position = next.length;
      next.push(rule);
      added += 1;
    }
    if (added === 0) {
      this.errorMessage = '所选预设已全部存在，未添加任何规则';
      return;
    }
    await this.commit(next);
    if (this.errorMessage.length === 0) {
      this.presetVisible = false;
      this.presetSelectedIds = [];
    }
  }

  // 预设面板的 key 要覆盖勾选态，否则点击后勾选框不刷新（与 ruleItemKey 同一类问题）。
  private presetItemKey(preset: ReaderHighlightRule): string {
    return `${preset.id}_${this.presetSelectedIds.includes(preset.id) ? 1 : 0}`;
  }

  private ruleStatus(rule: ReaderHighlightRule): string {
    if (!ReaderHighlightRuleEngine.isSupported(rule.pattern)) { return '此正则在本机不受支持'; }
    if (rule.targetScope !== 0 && rule.targetScope !== 2) {
      return '当前仅匹配正文全局规则';
    }
    // 批8 D 组（:923）：configName 是 JSON 数组，空=全局、非空=仅列出的排版。
    const names = configNamesOf(rule.configName);
    if (names.length > 0) {
      const applies = names.includes(this.currentConfigName);
      return `正文规则 · 仅排版【${names.join('、')}】${applies ? '（当前生效）' : '（当前不生效）'}`;
    }
    return rule.enabled ? '正文规则 · 已启用（所有排版）' : '正文规则 · 已停用';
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

  @Builder
  private buildRuleItem(rule: ReaderHighlightRule, index: number) {
    Row() {
      Column() {
        Text(rule.name).fontSize(TITLE_MEDIUM).fontColor('#E5E6EB').maxLines(1)
        Text(rule.pattern).fontSize(LABEL_SMALL).fontColor('#AEB0BA').maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 4 })
        Text(this.ruleStatus(rule)).fontSize(LABEL_SMALL)
          .fontColor(ReaderHighlightRuleEngine.isSupported(rule.pattern) ? '#AEB0BA' : this.themeColorError)
          .margin({ top: 4 })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start).onClick(() => this.startEdit(rule))
      Column() {
        UiSwitchControl({
          checked: rule.enabled,
          onChange: (enabled: boolean) => this.setEnabled(rule.id, enabled)
        })
        Row() {
          Text('↑').fontSize(LABEL_LARGE).fontColor('#B9C6FF').padding(5)
            .onClick(() => this.moveRule(rule.id, -1))
          Text('↓').fontSize(LABEL_LARGE).fontColor('#B9C6FF').padding(5)
            .onClick(() => this.moveRule(rule.id, 1))
          Text('删').fontSize(BODY_SMALL).fontColor(this.themeColorError).padding(5)
            .onClick(() => this.pendingDeleteId = rule.id)
        }
      }.alignItems(HorizontalAlign.End)
    }.width('100%').padding(12).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14).margin({ bottom: 8 })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 上游 AppModalBottomSheet：scrim 平台默认、圆角 28、抓手恒画（AppModalBottomSheet.kt:150）。
      // 两个居中确认/预设弹层仍是外层 Stack 的兄弟节点（zIndex 2/3 压在面板上），保留不动。
      ReaderSheetShell({
        scrimColor: '#52000000',
        panelColor: this.themeAppBackground.length > 0 ? '#00000000' : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated),
        panelHeight: '80%',
        onDismiss: () => this.onDismiss()
      }) {
        Column() {
        Row() {
          Text(this.singleMode ? '设置气泡' : (this.editorVisible ? (this.editId.length > 0 ? '编辑高亮规则' : '新建高亮规则') : '高亮规则'))
            .fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB').layoutWeight(1)
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').padding(8).onClick(() => this.onDismiss())
        }.width('100%').padding({ bottom: 12 })
        if (!this.editorVisible) {
          Text('仅匹配当前章节正文全局规则；不修改原文或划线笔记。')
            .fontSize(BODY_SMALL).fontColor('#AEB0BA').width('100%').margin({ bottom: 6 })
          if (this.chapterLength > ReaderHighlightRuleEngine.maximumChapterCharacters) {
            Text('当前章节超过 150000 个 UTF-16 字符，出于防卡顿保护，本章暂不执行正则。')
              .fontSize(LABEL_SMALL).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
          }
          if (this.draftRules.length > ReaderHighlightRuleEngine.maximumRuleCount) {
            Text('规则数超过 64 条，本次阅读暂不执行正则。')
              .fontSize(LABEL_SMALL).fontColor(this.themeColorError).width('100%').margin({ bottom: 10 })
          }
          if (this.draftRules.length === 0) {
            Column() {
              Text('还没有阅读高亮规则').fontSize(LABEL_MEDIUM).fontColor('#E5E6EB')
              Text('添加规则后，命中内容会在正文中即时套用样式。')
                .fontSize(BODY_SMALL).fontColor('#AEB0BA').margin({ top: 6 })
            }.width('100%').padding({ top: 26, bottom: 26 }).alignItems(HorizontalAlign.Center)
          } else {
            Scroll() {
              Column() {
                ForEach(this.draftRules, (rule: ReaderHighlightRule, index: number) => {
                  this.buildRuleItem(rule, index)
                }, (rule: ReaderHighlightRule) => this.ruleItemKey(rule))
              }.width('100%')
            }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
          }
          Row() {
            Text('预设规则').fontSize(LABEL_LARGE).fontColor('#C7C9D1')
              .padding({ left: 16, right: 16, top: 11, bottom: 11 })
              .backgroundColor(this.themeColorSurfaceElevated).borderRadius(22)
              .onClick(() => this.openPresets())
            Blank().layoutWeight(1)
            Text('＋ 新建规则').fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
              .padding({ left: 18, right: 18, top: 11, bottom: 11 })
              .backgroundColor('#B9C6FF').borderRadius(22).onClick(() => this.startCreate())
          }.width('100%').margin({ top: 12 })
        } else {
          Scroll() {
            Column() {
              // 分区 1：规则信息（上游 HighlightRuleEditSheet.kt:363-418）
              if (this.showRuleInfo) {
              this.SectionTitle('规则信息')
              Text('规则名称').fontSize(BODY_SMALL).fontColor('#BFC2CD').width('100%')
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
                Text('作用范围').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                Text(this.targetScopeLabel()).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12).onClick(() => this.cycleTargetScope())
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
              this.SectionTitle('样式设置')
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
                Text('下划线样式').fontSize(LABEL_MEDIUM).fontColor('#C7C9D1').layoutWeight(1)
                Text(this.underlineLabel()).fontSize(LABEL_MEDIUM).fontColor('#B9C6FF')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .backgroundColor(this.themeColorSurfaceElevated).borderRadius(12).onClick(() => this.cycleUnderlineMode())
              }.width('100%').margin({ bottom: 10 })
              // 上游 HighlightRuleEditSheet.kt:508-521：下划线粗细 0.1..10 dp、偏移 0..20 dp
              this.DecimalSliderRow('下划线粗细', this.editUnderlineWidth, 0.1, 10,
                (next: number) => { this.editUnderlineWidth = next; })
              this.DecimalSliderRow('下划线偏移', this.editUnderlineOffset, 0, 20,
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
              this.SectionTitle('预览效果')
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
              .padding(10).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(16).margin({ bottom: 12 })
              // 分区 4：命中排版（上游 :676-726 四个间距滑杆，dp 口径）
              this.SectionTitle('命中排版')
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
              this.ToggleRow('斜体', this.editItalic, (next: boolean) => this.editItalic = next)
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
          Row() {
            if (!this.singleMode) {
              Text('取消').fontSize(LABEL_LARGE).fontColor('#C7C9D1').padding(10)
                .onClick(() => this.editorVisible = false)
            }
            Blank().layoutWeight(1)
            if (!this.singleMode && this.editId.length > 0) {
              Text('删除').fontSize(LABEL_LARGE).fontColor(this.themeColorError).padding(10)
                .onClick(() => this.pendingDeleteId = this.editId)
            }
            Text(this.saving ? '保存中' : '保存').fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
              .padding({ left: 18, right: 18, top: 10, bottom: 10 })
              .backgroundColor('#B9C6FF').borderRadius(20)
              .onClick(() => this.saveRule())
          }.width('100%').margin({ top: 8 })
        }
        if (this.errorMessage.length > 0) {
          Text(this.errorMessage).fontSize(BODY_SMALL).fontColor(this.themeColorError).width('100%').margin({ top: 8 })
        }
        }
        .width('100%').padding(18)
      }
      if (this.pendingDeleteId.length > 0) {
        Column() {
          Text('删除这条阅读高亮规则？').fontSize(TITLE_MEDIUM).fontColor('#E5E6EB')
          Row() {
            Text('取消').fontSize(LABEL_LARGE).fontColor('#C7C9D1').padding(10)
              .onClick(() => this.pendingDeleteId = '')
            Text('删除').fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
              .padding({ left: 18, right: 18, top: 9, bottom: 9 })
              .backgroundColor(this.themeColorErrorContainer).borderRadius(18)
              .onClick(() => this.confirmDelete())
          }.width('100%').justifyContent(FlexAlign.End).margin({ top: 12 })
        }.width('82%').padding(18).backgroundColor(this.themeColorSurfaceTertiary).borderRadius(18).zIndex(2)
      }
      if (this.presetVisible) {
        Column() {
          Text('预设规则').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium).fontColor('#E5E6EB')
            .width('100%')
          Text('勾选后追加到规则列表；已存在的同 id 规则不会被覆盖，只补缺失的。')
            .fontSize(BODY_SMALL).fontColor('#AEB0BA').width('100%').margin({ top: 6, bottom: 12 })
          Scroll() {
            Column() {
              ForEach(ReaderHighlightRulePresets.rules(), (preset: ReaderHighlightRule) => {
                Row() {
                  Column() {
                    Text(preset.name).fontSize(TITLE_MEDIUM).fontColor('#E5E6EB').maxLines(1)
                    Text(preset.pattern).fontSize(LABEL_SMALL).fontColor('#AEB0BA').maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis }).margin({ top: 4 })
                    Text(this.presetStatus(preset)).fontSize(LABEL_SMALL)
                      .fontColor(this.isPresetSelectable(preset) ? '#AEB0BA' : this.themeColorError)
                      .margin({ top: 4 })
                  }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                  Checkbox()
                    .select(this.presetSelectedIds.includes(preset.id))
                    .enabled(this.isPresetSelectable(preset))
                    .onChange(() => this.togglePresetSelection(preset.id))
                }.width('100%').padding(12).backgroundColor(this.themeColorSurfaceSecondary).borderRadius(14)
                .margin({ bottom: 8 })
                .onClick(() => {
                  if (this.isPresetSelectable(preset)) { this.togglePresetSelection(preset.id); }
                })
              }, (preset: ReaderHighlightRule) => this.presetItemKey(preset))
            }.width('100%')
          }.edgeEffect(EdgeEffect.None).layoutWeight(1).scrollBar(BarState.Off)
          Row() {
            Text('取消').fontSize(LABEL_LARGE).fontColor('#C7C9D1').padding(10)
              .onClick(() => {
                this.presetVisible = false;
                this.presetSelectedIds = [];
                this.errorMessage = '';
              })
            Blank().layoutWeight(1)
            Text(this.saving ? '添加中' : `添加 ${this.presetSelectedIds.length} 条`)
              .fontSize(LABEL_LARGE).fontColor(this.themeColorOnPrimary)
              .padding({ left: 18, right: 18, top: 10, bottom: 10 })
              .backgroundColor('#B9C6FF').borderRadius(20)
              .onClick(() => this.applyPresets())
          }.width('100%').margin({ top: 10 })
        }
        .width('90%').height('72%').padding(18).backgroundColor(this.themeAppBackground.length > 0 ? Color.Transparent : (this.themePureBlack ? '#121212' : this.themeColorSurfaceElevated))
        .borderRadius(20).zIndex(3)
      }
    }
    .width('100%').height('100%').zIndex(1200)
  }
}
