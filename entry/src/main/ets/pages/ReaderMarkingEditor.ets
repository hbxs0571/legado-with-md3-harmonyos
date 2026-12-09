import { UiMenuItem, UiMenuPanel } from '../components/UiMenu';
import { ReaderMarking, ReaderMarkingEffect } from '../model/ReaderMarking';
import { ReaderMarkingRepository, StyleResult } from '../data/repository/ReaderMarkingRepository';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { ReaderHighlightRuleRepository } from '../data/repository/ReaderHighlightRuleRepository';
import { configNamesOf } from '../data/model/ReaderHighlightRuleEngine';
import { BODY_SMALL, LABEL_LARGE, LABEL_MEDIUM, LABEL_MEDIUM_LINE_HEIGHT, LABEL_SMALL, TITLE_LARGE, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 标记编辑器的样式来源菜单宽度。 */
const MARKING_MENU_WIDTH: number = 220;

// 与上游 MarkingEffect 枚举一致（7 种），已删除本地独有的「双下划线」。
// 两个数组按下标配对，增删必须同步。
const READER_MARKING_EFFECTS: ReaderMarkingEffect[] = [
  'solid', 'dashed', 'wave', 'strike', 'highlight', 'background', 'text'
];
const READER_MARKING_LABELS: string[] = [
  '实线下划线', '虚线下划线', '波浪下划线', '删除线', '强调线', '背景高亮', '文字颜色'
];
/**
 * 预设颜色，逐条对齐上游 MarkingSheet.kt:449-464 的 MarkingPresetColors（16 个）。
 * 上游用 ARGB int，这里统一用 #RRGGBB；#63C37D 与其 DEFAULT_COLOR(0xFF63C37D) 一致，
 * 所以新建标记的默认色保持不变。末尾 #111111 是上游的纯黑预设。
 */
const READER_MARKING_COLORS: string[] = [
  '#F44848', '#FF7417', '#FFC107', '#FFEB3B', '#9CCC65', '#22C55E', '#18B5A4', '#26C6DA',
  '#3B82F6', '#5C6BC0', '#9C27B0', '#A855F7', '#EC4899', '#9A4D0F', '#607D8B', '#111111'
];

/** 色板的行数（明度梯度），对齐上游 ColorPickerSheet 的 rows = 8。 */
const READER_PALETTE_ROWS: number[] = [0, 1, 2, 3, 4, 5, 6, 7];
/** 色板的列数（色相梯度），对齐上游 ColorPickerSheet 的 hueColumns = 12。 */
const READER_PALETTE_COLUMNS: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

/** HSL 转 #RRGGBB。色板取色用，hue 单位为度，saturation/lightness 取 0..1。 */
function hslToHex(hue: number, saturation: number, lightness: number): string {
  const normalizedHue = ((hue % 360) + 360) % 360;
  const chroma = (1 - Math.abs(2 * lightness - 1)) * saturation;
  const second = chroma * (1 - Math.abs(((normalizedHue / 60) % 2) - 1));
  const offset = lightness - chroma / 2;
  let red = 0;
  let green = 0;
  let blue = 0;
  if (normalizedHue < 60) {
    red = chroma;
    green = second;
  } else if (normalizedHue < 120) {
    red = second;
    green = chroma;
  } else if (normalizedHue < 180) {
    green = chroma;
    blue = second;
  } else if (normalizedHue < 240) {
    green = second;
    blue = chroma;
  } else if (normalizedHue < 300) {
    red = second;
    blue = chroma;
  } else {
    red = chroma;
    blue = second;
  }
  const channel = (value: number): string => {
    const scaled = Math.round((value + offset) * 255);
    const clamped = scaled < 0 ? 0 : (scaled > 255 ? 255 : scaled);
    return clamped.toString(16).padStart(2, '0');
  };
  return `#${channel(red)}${channel(green)}${channel(blue)}`.toUpperCase();
}

/** 色板第 row 行第 column 列的颜色：色相每列 30 度，明度每行递减。 */
function paletteColor(row: number, column: number): string {
  return hslToHex(column * 30, 0.78, 0.82 - row * 0.075);
}

/** 归一化手输色值，对齐上游 ColorPickerSheet.normalizeHexInput。 */
function normalizeHexInput(input: string): string {
  const trimmed = input.trim().toUpperCase();
  return trimmed.startsWith('#') ? `#${trimmed.substring(1)}` : trimmed;
}

/**
 * 解析 #RRGGBB 或 #AARRGGBB，对齐上游 ColorPickerSheet.parseHexColor。
 * 返回空串表示非法，渲染侧只认这两种长度。
 */
function normalizeColorText(input: string): string {
  const bare = input.trim().replace(/^#/, '');
  if (!/^(?:[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$/.test(bare)) {
    return '';
  }
  return `#${bare.toUpperCase()}`;
}

/** 高亮规则换算出的标记样式：只保留本地渲染侧认得的「效果 + 颜色」。 */
interface ReaderMarkingRuleStyle {
  effect: ReaderMarkingEffect;
  color: string;
}

/** ARGB 整数转 #RRGGBB（丢 alpha），对齐上游 MarkingEffect.colorOf 的展示口径。 */
function argbToHex(color: number | null | undefined): string | undefined {
  if (color === null || color === undefined) {
    return undefined;
  }
  const unsigned = color >>> 0;
  const channel = (value: number): string => value.toString(16).padStart(2, '0');
  return `#${channel((unsigned >>> 16) & 0xFF)}${channel((unsigned >>> 8) & 0xFF)}` +
    `${channel(unsigned & 0xFF)}`.toUpperCase();
}

/**
 * 下划线模式反推效果，对齐上游 MarkingEffect.fromStyle。
 * 上游只认 1/3/2/6/7，本地已与之一致（不再有「双下划线」）。
 * 4（双下划线）与 5（自定义 SVG）本地都没有对应效果，回退实线下划线。
 */
function effectFromUnderlineMode(mode: number): ReaderMarkingEffect | undefined {
  if (mode === 1) {
    return 'solid';
  }
  if (mode === 2) {
    return 'dashed';
  }
  if (mode === 3) {
    return 'wave';
  }
  if (mode === 6) {
    return 'strike';
  }
  if (mode === 7) {
    return 'highlight';
  }
  return undefined;
}

/**
 * 把一条高亮规则换算成本次标记的「效果 + 颜色」。
 * 这是方案 A 的有损映射：规则里的下划线粗细/偏移/SVG 路径、背景图、字体类字段
 * 本地渲染层本来就不支持，直接丢弃；颜色取下线色优先，其次背景色，再次字色。
 */
function ruleToMarkingStyle(rule: ReaderHighlightRule): ReaderMarkingRuleStyle {
  const underlineEffect = effectFromUnderlineMode(rule.underlineMode);
  let effect: ReaderMarkingEffect = underlineEffect !== undefined ? underlineEffect : 'solid';
  let color = argbToHex(rule.underlineColor);
  if (underlineEffect === undefined) {
    const background = argbToHex(rule.bgColor);
    const foreground = argbToHex(rule.textColor);
    if (rule.underlineMode === 0 && background !== undefined) {
      effect = 'background';
      color = background;
    } else if (rule.underlineMode === 0 && foreground !== undefined) {
      effect = 'text';
      color = foreground;
    }
  }
  if (color === undefined) {
    color = argbToHex(rule.textColor) ?? '#63C37D';
  }
  return { effect: effect, color: color };
}

/** 高亮规则的一行摘要，逐条对齐上游 HighlightRule.styleSummary()。 */
function ruleStyleSummary(rule: ReaderHighlightRule): string {
  const parts: string[] = [];
  if (rule.targetScope === 1) {
    parts.push(Strings.get('scope_title'));
  } else if (rule.targetScope === 2) {
    parts.push(Strings.get('scope_content'));
  } else {
    parts.push(Strings.get('target_all'));
  }
  const foreground = argbToHex(rule.textColor);
  if (foreground !== undefined) {
    parts.push(`字色 ${foreground}`);
  }
  const background = argbToHex(rule.bgColor);
  if (background !== undefined) {
    parts.push(`背景色 ${background}`);
  }
  if (rule.underlineMode !== 0) {
    let label = '下划线';
    if (rule.underlineMode === 1) {
      label = Strings.get('underline_solid');
    } else if (rule.underlineMode === 2) {
      label = Strings.get('underline_dashed');
    } else if (rule.underlineMode === 3) {
      label = Strings.get('underline_wave');
    } else if (rule.underlineMode === 4) {
      label = '双下划线';
    } else if (rule.underlineMode === 5) {
      label = Strings.get('underline_svg');
    } else if (rule.underlineMode === 6) {
      label = Strings.get('bookmark_mark_effect_strike');
    } else if (rule.underlineMode === 7) {
      label = Strings.get('bookmark_mark_effect_highlight');
    }
    const underlineColor = argbToHex(rule.underlineColor);
    parts.push(underlineColor !== undefined ? `${label} ${underlineColor}` : label);
  }
  if (rule.bgImage !== null && rule.bgImage !== undefined && rule.bgImage.length > 0) {
    const fit = rule.bgImageFit ?? 0;
    if (fit === 1) {
      parts.push('背景图(拉伸)');
    } else if (fit === 2) {
      parts.push('背景图(裁剪)');
    } else if (fit === 3) {
      parts.push('背景图(九宫格)');
    } else {
      parts.push('背景图(平铺)');
    }
  }
  return parts.join(' · ');
}

/** 编辑一次选区标记的样式与备注。 */
@Component
export struct ReaderMarkingEditor {
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#6A6D77';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorSurfaceElevated') themeColorSurfaceElevated: string = '#FFFFFF';
  // 批3：C 类字面量改走主题色位，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#111217';
  @StorageProp('themeColorSurfaceHighest') themeColorSurfaceHighest: string = '#1D1E24';
  @StorageProp('themeColorSurfaceBright') themeColorSurfaceBright: string = '#383A32';
  // 批4：效果/规则选中态改走 secondaryContainer，默认值取本地默认配色「草野」夜档真值。
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#404A33';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#1B1C22';
  @StorageProp('themeAppBackground') themeAppBackground: string = '';
  @StorageProp('themePureBlack') themePureBlack: boolean = false;
  @Prop marking: ReaderMarking = {
    id: '', bookId: '', bookName: '', bookAuthor: '', bookUrl: '', chapterIndex: 0, chapterName: '',
    chapterPosition: 0, endPosition: 1, selectedText: '', contextBefore: '', contextAfter: '',
    effect: 'solid', color: '#63C37D', note: '', enabled: true, createdAt: 0, updatedAt: 0
  };
  @Prop isNew: boolean = true;
  /**
   * 上一次用过的标记样式（上游 TextProcessStyle 的 JSON，ReadSettings.kt:54）。
   * 只影响「新建标记」的预选样式；编辑已有标记时仍以标记自身存的样式为准，
   * 与上游 MarkingSelectionMenu.kt:166 `state.editing?.styleJson ?: lastMarkingStyle` 同序。
   */
  @Prop lastMarkingStyle: string = '';
  @State effect: ReaderMarkingEffect = 'solid';
  @State color: string = '#63C37D';
  @State note: string = '';
  /** 自定义取色面板是否展开。上游是独立 ColorPickerSheet，这里内联在同一面板内。 */
  @State colorPickerVisible: boolean = false;
  /** 取色面板里手输的色值，切换色板时同步。 */
  @State colorInput: string = '';
  /**
   * 样式来源。对齐上游 MarkingSelectionMenu.kt:181 `useRules` 默认 false（自定义样式）——
   * 只有当前样式恰好命中某条高亮规则时才自动切到「复用已有规则」（:231-234）。
   * 这样打开面板就能直接看到预选的效果与颜色，不会被规则列表盖住。
   */
  @State useRule: boolean = false;
  @State styleSourceVisible: boolean = false;
  /** 当前选中的规则 id，空串表示未选。 */
  @State selectedRuleId: string = '';
  /** 可选的高亮规则快照，打开面板时异步载入。 */
  @State highlightRules: ReaderHighlightRule[] = [];
  onSave: (effect: ReaderMarkingEffect, color: string, note: string) => void =
    (_effect: ReaderMarkingEffect, _color: string, _note: string) => {};
  onDelete: () => void = () => {};
  onClose: () => void = () => {};

  aboutToAppear(): void {
    this.effect = this.marking.effect;
    this.color = this.marking.color;
    this.note = this.marking.note;
    this.colorInput = this.marking.color;
    this.applyLastMarkingStyle();
    this.loadHighlightRules();
  }

  /**
   * 新建标记时沿用上一次的样式，对齐上游 lastMarkingStyle 的「连续标注默认沿用」语义。
   * 编辑已有标记不走这里（样式来自标记自身）；没有历史或解析失败时保持默认。
   */
  private applyLastMarkingStyle(): void {
    if (!this.isNew || this.lastMarkingStyle.length === 0) {
      return;
    }
    const stored: StyleResult = appContainer().readerMarking.decodeStyle(this.lastMarkingStyle);
    this.effect = stored.effect;
    this.pickColor(stored.color);
  }

  /** 载入高亮规则供「复用规则」列出；失败时保持空列表，面板退化为只能自定义。 */
  private async loadHighlightRules(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.highlightRules = await appContainer().readerHighlightRule.load(context);
    } catch (_) {
      this.highlightRules = [];
    }
    this.selectRuleMatchingCurrentStyle();
  }

  /**
   * 当前样式命中某条高亮规则时自动切到「复用已有规则」并选中它，
   * 对齐上游 MarkingSelectionMenu.kt:231-234 的
   * `highlightRules.firstOrNull { it.toProcessStyle() == storedStyle }`。
   */
  private selectRuleMatchingCurrentStyle(): void {
    const matched = this.highlightRules.find((rule: ReaderHighlightRule) => {
      const style = ruleToMarkingStyle(rule);
      return style.effect === this.effect && style.color === this.color;
    });
    if (matched === undefined) {
      return;
    }
    this.useRule = true;
    this.selectedRuleId = matched.id;
  }

  /**
   * 选中/取消选中一条规则。选中时立刻把规则换算成「效果 + 颜色」写进现有状态，
   * 保存路径与自定义完全一致，不需要给 ReaderMarking 增加规则字段。
   */
  private pickRule(rule: ReaderHighlightRule): void {
    if (this.selectedRuleId === rule.id) {
      this.selectedRuleId = '';
      return;
    }
    this.selectedRuleId = rule.id;
    const style = ruleToMarkingStyle(rule);
    this.effect = style.effect;
    this.pickColor(style.color);
  }

  /** 规则列表里的一行：名称 + 摘要，停用与限定排版的规则额外标注，避免选了不生效还不知道。 */
  private ruleLabel(rule: ReaderHighlightRule): string {
    const name = rule.name.trim().length > 0 ? rule.name : (rule.pattern.trim().length > 0 ? rule.pattern : '.*');
    const summary = ruleStyleSummary(rule);
    return summary.length > 0 ? `${name}　${summary}` : name;
  }

  /** 规则在当前阅读环境下是否会真的生效，用于列表尾部提示。 */
  private ruleHint(rule: ReaderHighlightRule): string {
    if (!rule.enabled) {
      return '已停用';
    }
    // 批8 D 组（:923）：configName 是 JSON 数组，空=全局、非空=仅列出的排版生效。
    const names = configNamesOf(rule.configName);
    if (names.length > 0) {
      return `仅排版：${names.join('、')}`;
    }
    return '';
  }

  /** 当前颜色是否属于 15 个预设色之外（决定尾部按钮显示取色图标还是该色）。 */
  private isCustomColor(): boolean {
    return READER_MARKING_COLORS.indexOf(this.color) < 0;
  }

  /** 选中预设色或色板色后同步手输框。 */
  private pickColor(value: string): void {
    this.color = value;
    this.colorInput = value;
  }

  /** 取色面板：8 行 × 12 列的色板 + 手输色值，对齐上游 ColorPickerSheet。 */
  @Builder
  private ColorPickerPanel() {
    Column() {
      Row() {
        Text('自定义颜色').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
        Text('关闭').fontSize(BODY_SMALL).fontColor(this.themeColorAccent)
          .onClick(() => this.colorPickerVisible = false)
      }.width('100%').margin({ bottom: 6 })
      Column() {
        ForEach(READER_PALETTE_ROWS, (row: number) => {
          Row() {
            ForEach(READER_PALETTE_COLUMNS, (column: number) => {
              Row()
                .width(20).height(20).borderRadius(4)
                .backgroundColor(paletteColor(row, column))
                .margin({ right: 3, bottom: 3 })
                .onClick(() => this.pickColor(paletteColor(row, column)))
            }, (column: number) => `${row}-${column}`)
          }.width('100%')
        }, (row: number) => `row-${row}`)
      }.width('100%')
      Row() {
        Row().width(28).height(28).borderRadius(7)
          .backgroundColor(normalizeColorText(this.colorInput).length > 0
            ? normalizeColorText(this.colorInput) : this.themeColorSurfaceTertiary)
          .margin({ right: 8 })
        TextInput({ text: this.colorInput, placeholder: '#RRGGBB' })
          .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
          .backgroundColor(this.themeColorSurfacePrimary).layoutWeight(1)
          .onChange((value: string) => {
            // 手输框实时同步到选中色：合法立即生效，非法保留文本待用户改完
            this.colorInput = normalizeHexInput(value);
            const resolved = normalizeColorText(this.colorInput);
            if (resolved.length > 0) {
              this.color = resolved;
            }
          })
      }.width('100%').margin({ top: 8 })
      Text('支持 #RRGGBB 与 #AARRGGBB；背景高亮会自动叠加约 20% 透明度。')
        .fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary).width('100%').margin({ top: 6 })
    }
    .width('100%').padding(10).backgroundColor(this.themeColorSurfaceHighest).borderRadius(12)
    .margin({ top: 8 })
  }

  /** 样式来源下拉：卡片式菜单，当前项右侧带勾。 */
  private styleSourceItems(): UiMenuItem[] {
    return [
      { key: 'rule', title: '复用已有规则', selected: this.useRule },
      { key: 'custom', title: '自定义样式', selected: !this.useRule }
    ];
  }

  @Builder
  private StyleSourceMenu() {
    UiMenuPanel({
      items: this.styleSourceItems(),
      panelWidth: MARKING_MENU_WIDTH,
      onSelect: (key: string) => {
        this.styleSourceVisible = false;
        this.useRule = key === 'rule';
      }
    })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#66000000').onClick(() => this.onClose())
      Column() {
        Row() {
          Text(this.isNew ? '划线与笔记' : '编辑标记').fontSize(TITLE_LARGE).fontWeight(FontWeight.Medium)
            .fontColor('#E5E6EB').layoutWeight(1)
          Text('关闭').fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).onClick(() => this.onClose())
        }.width('100%').margin({ bottom: 10 })
        Text(this.marking.bookName).fontSize(LABEL_MEDIUM).fontColor('#D9DAE0').maxLines(1).width('100%')
        Text(this.marking.chapterName).fontSize(BODY_SMALL).fontColor(this.themeColorAccent).maxLines(1).width('100%')
          .margin({ top: 3, bottom: 8 })
        // 取色面板展开后内容会超出一屏，中间这部分必须能滚动，
        // 否则「笔记」与底部按钮会被挤出屏幕而无法保存。
        Scroll() {
          Column() {
            Scroll() {
              Text(this.marking.selectedText).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).lineHeight(LABEL_MEDIUM_LINE_HEIGHT)
                .width('100%')
            }.edgeEffect(EdgeEffect.None).height(76).width('100%').padding(9).backgroundColor(this.themeColorSurfacePrimary).borderRadius(10)
            // 样式来源：对齐上游 MarkingSheet.kt:175 的 TinyDropdownSettingItem。
            Row() {
              Text(Strings.get('bookmark_mark_style_source')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).layoutWeight(1)
              Text(this.useRule ? '复用已有规则' : '自定义样式')
                .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent)
                .padding({ left: 8, right: 8, top: 5, bottom: 5 })
                .onClick(() => { this.styleSourceVisible = !this.styleSourceVisible; })
                .bindPopup(this.styleSourceVisible, {
                  builder: this.StyleSourceMenu,
                  placement: Placement.BottomRight,
                  popupColor: '#00000000',
                  enableArrow: false,
                  autoCancel: true,
                  width: MARKING_MENU_WIDTH,
                  onStateChange: (event: PopupStateChangeParam) => { this.styleSourceVisible = event.isVisible; }
                })
            }.width('100%').margin({ top: 10, bottom: 5 })
            if (this.useRule) {
              if (this.highlightRules.length === 0) {
                Text('还没有高亮规则，可切到「自定义样式」直接设置')
                  .fontSize(BODY_SMALL).fontColor(this.themeColorTextTertiary).width('100%')
                  .padding({ top: 10, bottom: 10 })
              } else {
                Column() {
                  ForEach(this.highlightRules, (rule: ReaderHighlightRule) => {
                    Row() {
                      Text(this.selectedRuleId === rule.id ? '✓' : '')
                        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorAccent).width(18)
                      Column() {
                        Text(this.ruleLabel(rule)).fontSize(LABEL_MEDIUM)
                          .fontColor(this.selectedRuleId === rule.id ? '#E7E9F5' : '#C5C7D0')
                          .maxLines(2).width('100%')
                        if (this.ruleHint(rule).length > 0) {
                          Text(this.ruleHint(rule)).fontSize(LABEL_SMALL).fontColor(this.themeColorTextTertiary)
                            .width('100%').margin({ top: 2 })
                        }
                      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                    }.width('100%')
                      .padding({ left: 8, right: 8, top: 9, bottom: 9 })
                      .backgroundColor(this.selectedRuleId === rule.id ? this.themeColorSecondaryContainer : this.themeColorSurfaceHighest)
                      .borderRadius(10).margin({ bottom: 4 })
                      .onClick(() => this.pickRule(rule))
                  }, (rule: ReaderHighlightRule) => rule.id)
                }.width('100%')
              }
            }
            if (!this.useRule) {
            Text(Strings.get('style')).fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).margin({ top: 10, bottom: 5 })
              .alignSelf(ItemAlign.Start)
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(READER_MARKING_EFFECTS, (item: ReaderMarkingEffect, index: number) => {
                Text(READER_MARKING_LABELS[index] ?? Strings.get('content_process_user_underline'))
                  .fontSize(LABEL_SMALL).fontColor(this.effect === item ? '#E7E9F5' : '#B9BBC5')
                  .padding({ left: 9, right: 9, top: 7, bottom: 7 }).margin({ right: 6, bottom: 5 })
                  .backgroundColor(this.effect === item ? this.themeColorSecondaryContainer : this.themeColorSurfaceTertiary).borderRadius(14)
                  .onClick(() => this.effect = item)
              }, (item: ReaderMarkingEffect) => item)
            }.width('100%')
            Text('颜色').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).margin({ top: 2, bottom: 5 }).alignSelf(ItemAlign.Start)
            // 上游是横向滚动的单行色带，但本地面板外层套了「点空白关闭」的遮罩，
            // 横向手势会被遮罩吃掉，所以改成换行排列，与上方「样式」的排布一致。
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(READER_MARKING_COLORS, (item: string) => {
                // 色格口径对齐上游 MarkingSheet.kt:288-296：32dp 圆形 + 2dp 描边标记选中。
                Stack() {
                  Row().width(32).height(32).backgroundColor(item).borderRadius(16)
                    .border({ width: item === this.color ? 2 : 0, color: '#E7E9F5' })
                }.width(38).height(38).margin({ right: 7, bottom: 4 })
                  .onClick(() => this.pickColor(item))
              }, (item: string) => item)
              // 尾部自定义色：对齐上游 MarkingSheet.kt:305-310，未选自定义色时显示取色图标
              Stack() {
                Row().width(32).height(32).borderRadius(16)
                  .backgroundColor(this.isCustomColor() ? this.color : this.themeColorSurfaceTertiary)
                  .border({ width: this.isCustomColor() ? 2 : 1, color: this.isCustomColor() ? '#E7E9F5' : '#4A4C56' })
                if (!this.isCustomColor()) {
                  Text('+').fontSize(LABEL_MEDIUM).fontColor('#B9BBC5')
                }
              }.width(38).height(38).margin({ bottom: 4 })
                .onClick(() => {
                  this.colorInput = this.color;
                  this.colorPickerVisible = !this.colorPickerVisible;
                })
            }.width('100%')
            if (this.colorPickerVisible) {
              this.ColorPickerPanel()
            }
            }
            Text('笔记').fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextSecondary).margin({ top: 8, bottom: 5 }).alignSelf(ItemAlign.Start)
            TextArea({ text: this.note, placeholder: '添加笔记（可选）' })
              .fontSize(TITLE_SMALL).fontColor(this.themeColorTextPrimary).placeholderColor(this.themeColorTextTertiary)
              .backgroundColor(this.themeColorSurfacePrimary).height(82).width('100%')
              .onChange((value: string) => this.note = value)
          }.width('100%').alignItems(HorizontalAlign.Start)
        }.edgeEffect(EdgeEffect.None).width('100%').layoutWeight(1).scrollBar(BarState.Off).align(Alignment.Top)
        // 按钮行固定在面板底部，不随中间内容滚动，保证取色面板展开时依然可保存。
        Row() {
          if (!this.isNew) {
            Text('删除').fontSize(LABEL_MEDIUM).fontColor('#F2A6A6')
              .padding({ left: 10, right: 10, top: 9, bottom: 9 }).onClick(() => this.onDelete())
          }
          Blank()
          Text('取消').fontSize(LABEL_MEDIUM).fontColor('#C5C7D0')
            .padding({ left: 10, right: 10, top: 9, bottom: 9 }).onClick(() => this.onClose())
          Text('保存').fontSize(LABEL_MEDIUM).fontColor('#D7DFFB')
            .padding({ left: 16, right: 16, top: 9, bottom: 9 })
            .backgroundColor(this.themeColorSecondaryContainer).borderRadius(18)
            .onClick(() => this.onSave(this.effect, this.color, this.note))
        }.width('100%').margin({ top: 10 })
      }.width('calc(100% - 32vp)').padding(16).backgroundColor(this.themeColorSurfaceBright).borderRadius(20)
        .margin({ bottom: 12 })
        // 面板高度最多占满屏幕，超过时由中间的 Scroll 消化，避免内容溢出到屏幕外。
        .constraintSize({ maxHeight: '100%' })
    }.width('100%').height('100%')
  }
}
