import { ReaderMarkingEffect } from '../model/ReaderMarking';
import { ReaderHighlightRule } from '../model/ReaderHighlightRule';
import { AppGlyph } from '../components/AppGlyph';
import { BODY_SMALL, LABEL_MEDIUM, LABEL_SMALL, TITLE_SMALL } from '../components/typography/TypographyTokens';
import { Strings } from '../lib/Strings';

/**
 * 划词菜单「行内快速标记」卡片。
 *
 * 上游是 `ui/book/read/MarkingSelectionMenu.kt`：一张贴着选区的卡片，从上到下依次是
 * 颜色行（16 个预设色 + 复用高亮规则 + 自定义颜色）、样式行（7 个效果格）或高亮规则行、
 * 备注框、删除按钮。卡片没有标题、没有关闭按钮，靠点击外部或返回键收起
 * （`PopupProperties(focusable = true, dismissOnBackPress = true, dismissOnClickOutside = true)`）。
 *
 * 本地是自绘浮层（不改 bindSheet / Popup，见 de 表 E-58），所以「点外部关闭」由宿主的
 * 透明遮罩承担；卡片本身按上游逐项还原：宽度 = 窗宽 − 32、圆角 16、阴影 10dp、
 * 点样式/颜色即落库、备注 450ms 防抖自动保存。
 */

/** 样式枚举顺序对齐上游 `MarkingEffect.entries`：SOLID, WAVE, DASHED, STRIKE, HIGHLIGHT, BG, TEXT。 */
const QUICK_MARK_EFFECTS: ReaderMarkingEffect[] = [
  'solid', 'wave', 'dashed', 'strike', 'highlight', 'background', 'text'
];
/** 文案对齐上游 `MarkingEffect.labelRes()`（values-zh-rCN/strings.xml:382-388）。 */
const QUICK_MARK_LABELS: string[] = [
  '单实线', '波浪线', '虚线', '删除线', '荧光', '背景色', '字体色'
];
/** 图标对齐上游 `MarkingEffectIcon`（FormatUnderlined / Waves / MoreHoriz / StrikethroughS / Highlight / FormatColorFill / FormatColorText）。 */
const QUICK_MARK_ICONS: Resource[] = [
  $r('app.media.marking_effect_solid'),
  $r('app.media.marking_effect_wave'),
  $r('app.media.marking_effect_dashed'),
  $r('app.media.marking_effect_strike'),
  $r('app.media.marking_effect_highlight'),
  $r('app.media.marking_effect_background'),
  $r('app.media.marking_effect_text')
];

/**
 * 预设色，逐条对齐上游 `MarkingSheet.kt:449-465` 的 MarkingPresetColors（16 个）。
 * 上游用 ARGB int，这里统一 #RRGGBB；默认色 #63C37D 与其 DEFAULT_COLOR(0xFF63C37D) 一致。
 */
const QUICK_MARK_COLORS: string[] = [
  '#F44848', '#FF7417', '#FFC107', '#FFEB3B', '#9CCC65', '#22C55E', '#18B5A4', '#26C6DA',
  '#3B82F6', '#5C6BC0', '#9C27B0', '#A855F7', '#EC4899', '#9A4D0F', '#607D8B', '#111111'
];

/** 备注自动保存的防抖时长，对齐上游 `MarkingSelectionMenu.kt:223-228` 的 `delay(450)`。 */
const NOTE_DEBOUNCE_MS: number = 450;

@Component
export struct ReaderQuickMarkPanel {
  @StorageProp('themeColorSurfaceSecondary') themeColorSurfaceSecondary: string = '#FFFFFF';
  @StorageProp('themeColorSurfaceTertiary') themeColorSurfaceTertiary: string = '#F0F1F5';
  @StorageProp('themeColorSurfacePrimary') themeColorSurfacePrimary: string = '#FFFFFF';
  @StorageProp('themeColorTextPrimary') themeColorTextPrimary: string = '#1B1C22';
  @StorageProp('themeColorTextSecondary') themeColorTextSecondary: string = '#2E3038';
  @StorageProp('themeColorTextTertiary') themeColorTextTertiary: string = '#7A7D89';
  @StorageProp('themeColorAccent') themeColorAccent: string = '#3F5BD9';
  @StorageProp('themeColorOutlineVariant') themeColorOutlineVariant: string = '#C7C9D4';
  @StorageProp('themeColorSecondaryContainer') themeColorSecondaryContainer: string = '#DCE7C8';
  @StorageProp('themeColorOnSecondaryContainer') themeColorOnSecondaryContainer: string = '#1B1B21';
  @StorageProp('themeColorError') themeColorError: string = '#BA1A1A';

  /** 卡片宽度：上游 `windowSize.width.toDp() - 32.dp`，由宿主算好传入。 */
  @Prop panelWidth: number = 300;
  /** 当前选中的样式，由阅读页持有。 */
  @Prop quickStyle: ReaderMarkingEffect = 'solid';
  /** 当前选中的颜色（#RRGGBB），由阅读页持有。 */
  @Prop quickColor: string = '#63C37D';
  /** 备注草稿，同上。 */
  @Prop quickNote: string = '';
  /** 命中已有标记时为 true（多显示「删除笔记」）。 */
  @Prop existingMarking: boolean = false;
  /** 可用高亮规则（上游 `state.highlightRules`），由阅读页从仓储加载后传入。 */
  @Prop highlightRules: ReaderHighlightRule[] = [];

  /** 点样式格：立即落库（上游 `style = effect.toStyle(selectedColor); onApply(style, note)`）。 */
  onStyleChange: (style: ReaderMarkingEffect, color: string) => void =
    (_style: ReaderMarkingEffect, _color: string) => {};
  /** 点预设色：立即落库并退出规则模式。 */
  onColorChange: (color: string) => void = (_color: string) => {};
  /** 点高亮规则：立即落库。 */
  onRulePick: (rule: ReaderHighlightRule) => void = (_rule: ReaderHighlightRule) => {};
  /** 点「自定义颜色」：由宿主弹取色器（上游 ColorPickerSheet）。 */
  onCustomColor: () => void = () => {};
  /** 备注变化：宿主更新草稿并重绘预览。 */
  onNoteChange: (note: string) => void = (_note: string) => {};
  /** 备注防抖到期后的自动落库。 */
  onAutoApply: () => void = () => {};
  onDelete: () => void = () => {};

  /** 是否处于「复用高亮规则」模式（上游 `useRules`）。 */
  @State useRules: boolean = false;
  /** 选中的规则 id（上游 `selectedRuleId`）。 */
  @State selectedRuleId: string = '';

  /** 备注防抖定时器。 */
  private noteTimer: number = -1;

  aboutToAppear(): void {
    // 已命中标记时按当前样式反查是否有匹配规则（上游 MarkingSelectionMenu.kt:222 的
    // `LaunchedEffect(storedStyle, state.highlightRules)`：找到就自动切到规则模式）。
    const matched = this.matchRule(this.quickStyle, this.quickColor);
    if (matched !== undefined) {
      this.useRules = true;
      this.selectedRuleId = matched.id;
    }
  }

  aboutToDisappear(): void {
    this.clearNoteTimer();
  }

  private clearNoteTimer(): void {
    if (this.noteTimer >= 0) {
      clearTimeout(this.noteTimer);
      this.noteTimer = -1;
    }
  }

  /**
   * 按「效果 + 颜色」反查高亮规则，等价上游 `firstOrNull { it.toProcessStyle() == storedStyle }`。
   * 本地规则的样式字段是分开存的，这里按效果对应的字段逐一比对。
   */
  private matchRule(effect: ReaderMarkingEffect, color: string): ReaderHighlightRule | undefined {
    const target = color.toUpperCase();
    for (let index = 0; index < this.highlightRules.length; index++) {
      const rule = this.highlightRules[index];
      if (rule === undefined || !rule.enabled) {
        continue;
      }
      const ruleColor = this.ruleColor(rule);
      if (ruleColor === undefined || ruleColor.toUpperCase() !== target) {
        continue;
      }
      if (this.effectOfRule(rule) === effect) {
        return rule;
      }
    }
    return undefined;
  }

  /** 规则的下划线模式反推效果，对齐上游 `MarkingEffect.fromStyle`。 */
  private effectOfRule(rule: ReaderHighlightRule): ReaderMarkingEffect {
    if (rule.underlineMode === 1) {
      return 'solid';
    }
    if (rule.underlineMode === 2) {
      return 'dashed';
    }
    if (rule.underlineMode === 3) {
      return 'wave';
    }
    if (rule.underlineMode === 6) {
      return 'strike';
    }
    if (rule.underlineMode === 7) {
      return 'highlight';
    }
    if (rule.underlineMode === 0 && rule.bgColor !== undefined) {
      return 'background';
    }
    if (rule.underlineMode === 0 && rule.textColor !== undefined) {
      return 'text';
    }
    return 'solid';
  }

  /** 规则的展示色：下划线色优先，其次字色，再次背景色（对齐上游 MarkingRuleTile 的色点取色）。 */
  private ruleColor(rule: ReaderHighlightRule): string | undefined {
    const underline = this.argbToHex(rule.underlineColor);
    if (underline !== undefined) {
      return underline;
    }
    const foreground = this.argbToHex(rule.textColor);
    if (foreground !== undefined) {
      return foreground;
    }
    return this.argbToHex(rule.bgColor);
  }

  /** ARGB 整数转 #RRGGBB（丢 alpha），对齐上游 `MarkingEffect.colorOf` 的展示口径。 */
  private argbToHex(color: number | null | undefined): string | undefined {
    if (color === null || color === undefined) {
      return undefined;
    }
    const unsigned = color >>> 0;
    const channel = (value: number): string => value.toString(16).padStart(2, '0');
    return `#${channel((unsigned >>> 16) & 0xFF)}${channel((unsigned >>> 8) & 0xFF)}` +
      `${channel(unsigned & 0xFF)}`.toUpperCase();
  }

  /** 规则标题：名称优先，空则退回正则（对齐上游 `rule.name.ifBlank { rule.displayPattern() }`）。 */
  private ruleLabel(rule: ReaderHighlightRule): string {
    const name = rule.name.trim();
    return name.length > 0 ? name : rule.pattern;
  }

  /** 色块上的勾选色：亮底用黑勾、暗底用白勾（对齐上游 `Color(color).luminance() > 0.5f`）。 */
  private checkTint(color: string): string {
    const normalized = color.replace('#', '');
    if (normalized.length < 6) {
      return '#FFFFFF';
    }
    const red = parseInt(normalized.substring(0, 2), 16);
    const green = parseInt(normalized.substring(2, 4), 16);
    const blue = parseInt(normalized.substring(4, 6), 16);
    const luminance = (0.299 * red + 0.587 * green + 0.114 * blue) / 255;
    return luminance > 0.5 ? '#000000' : '#FFFFFF';
  }

  private styleIndex(effect: ReaderMarkingEffect): number {
    const index = QUICK_MARK_EFFECTS.indexOf(effect);
    return index >= 0 ? index : 0;
  }

  /** 圆角按钮（上游 `RoundIconButton`：26dp 圆、1dp 描边、图标 15dp）。 */
  @Builder RoundIconButton(icon: Resource, active: boolean, label: string, action: () => void) {
    Stack({ alignContent: Alignment.Center }) {
      Image(icon).width(15).height(15)
        .fillColor(active ? this.themeColorOnSecondaryContainer : this.themeColorTextSecondary)
    }
    .width(26).height(26)
    .borderRadius(13)
    .border({ width: 1, color: this.themeColorOutlineVariant })
    .backgroundColor(active ? this.themeColorSecondaryContainer : Color.Transparent)
    .onClick(action)
    .accessibilityText(label)
  }

  /** 颜色行：复用规则按钮 + 16 个预设色 + 自定义颜色按钮（上游 `MarkingColorRow`）。 */
  @Builder ColorRow() {
    Scroll() {
      Row({ space: 8 }) {
        this.RoundIconButton($r('app.media.profile_rule'), this.useRules, '复用高亮规则', () => {
          this.useRules = !this.useRules;
          if (!this.useRules) {
            this.selectedRuleId = '';
          }
        })
        ForEach(QUICK_MARK_COLORS, (color: string) => {
          Stack({ alignContent: Alignment.Center }) {
            Circle().width(26).height(26).fill(color)
            if (!this.useRules && this.quickColor.toUpperCase() === color.toUpperCase()) {
              AppGlyph({ name: 'profileCheck', glyphSize: 16, tint: this.checkTint(color) })
            }
          }
          .width(26).height(26)
          .borderRadius(13)
          .onClick(() => {
            this.useRules = false;
            this.selectedRuleId = '';
            this.onColorChange(color);
          })
          .accessibilityText(`颜色 ${color}`)
        }, (color: string) => color)
        this.RoundIconButton($r('app.media.reader_info_palette'), false, '自定义颜色', () => {
          this.onCustomColor();
        })
      }
      .padding({ left: 2, right: 2 })
      .alignItems(VerticalAlign.Center)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  /** 高亮规则行：规则色点 + 名称（上游 `MarkingRuleTile`）。 */
  @Builder RuleRow() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(this.highlightRules, (rule: ReaderHighlightRule) => {
          Column({ space: 4 }) {
            Circle().width(24).height(24)
              .fill(this.ruleColor(rule) ?? '#63C37D')
            Text(this.ruleLabel(rule))
              .fontSize(LABEL_SMALL).fontColor(this.themeColorTextPrimary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .padding({ left: 10, right: 10, top: 7, bottom: 7 })
          .borderRadius(16)
          .backgroundColor(this.selectedRuleId === rule.id ? this.themeColorSecondaryContainer : Color.Transparent)
          .onClick(() => {
            this.selectedRuleId = rule.id;
            this.onRulePick(rule);
          })
        }, (rule: ReaderHighlightRule) => rule.id)
      }
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  /** 样式行：23dp 图标 + labelSmall 文案（上游 `MarkingEffectTile`）。 */
  @Builder EffectRow() {
    Scroll() {
      Row({ space: 5 }) {
        ForEach(QUICK_MARK_EFFECTS, (item: ReaderMarkingEffect, index: number) => {
          Column({ space: 2 }) {
            Image(QUICK_MARK_ICONS[index]).width(23).height(23)
              .fillColor(this.quickStyle === item ? this.themeColorOnSecondaryContainer : this.themeColorTextSecondary)
            Text(QUICK_MARK_LABELS[index])
              .fontSize(LABEL_SMALL)
              .fontColor(this.quickStyle === item ? this.themeColorOnSecondaryContainer : this.themeColorTextSecondary)
              .maxLines(1)
          }
          .padding({ left: 7, right: 7, top: 8, bottom: 8 })
          .borderRadius(12)
          .backgroundColor(this.quickStyle === item ? this.themeColorSecondaryContainer : Color.Transparent)
          .onClick(() => {
            this.useRules = false;
            this.selectedRuleId = '';
            this.onStyleChange(item, this.quickColor);
          })
        }, (item: ReaderMarkingEffect) => item)
      }
      .padding({ left: 2, right: 2 })
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  build() {
    Column({ space: 8 }) {
      this.ColorRow()
      if (this.useRules && this.highlightRules.length > 0) {
        this.RuleRow()
      } else {
        this.EffectRow()
      }

      // 备注框：上游 `heightIn(min = 88.dp)`，高度内容驱动而非定高。
      TextArea({ placeholder: Strings.get('bookmark_mark_note_hint'), text: this.quickNote })
        .fontSize(LABEL_MEDIUM).fontColor(this.themeColorTextPrimary)
        .placeholderColor(this.themeColorTextTertiary)
        .backgroundColor(this.themeColorSurfaceTertiary)
        .width('100%')
        .constraintSize({ minHeight: 88 })
        .onChange((value: string) => {
          this.onNoteChange(value);
          // 上游 LaunchedEffect(note, noteDirty) { delay(450); onApply(style, note) }
          this.clearNoteTimer();
          this.noteTimer = setTimeout(() => {
            this.noteTimer = -1;
            this.onAutoApply();
          }, NOTE_DEBOUNCE_MS);
        })

      if (this.existingMarking) {
        Row({ space: 6 }) {
          AppGlyph({ name: 'delete', glyphSize: 16, tint: this.themeColorError })
          Text(Strings.get('bookmark_mark_delete_note')).fontSize(BODY_SMALL).fontColor(this.themeColorError)
        }
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(20)
        .border({ width: 1, color: this.themeColorOutlineVariant })
        .alignSelf(ItemAlign.End)
        .onClick(() => {
          this.clearNoteTimer();
          this.onDelete();
        })
      }
    }
    .width(this.panelWidth)
    .padding({ left: 10, right: 10, top: 12, bottom: 12 })
    .backgroundColor(this.themeColorSurfacePrimary)
    .borderRadius(16)
    .shadow({ radius: 10, color: '#33000000', offsetX: 0, offsetY: 4 })
  }
}
