/**
 * 由上游 `app/src/main/java/io/legado/app/domain/gateway/ReadStyleMutation.kt` 逐条转换。
 *
 * 转换约定见 `tmp/_d_gwgen.py`：`Flow<T>` / `StateFlow<T>` → `Promise<T>`
 * （本地无 Flow，一次性取全量）、`suspend fun` → `Promise`、可空 → `| undefined`。
 *
 * 上游 `sealed interface ReadStyleMutation` 的六个 `data class` 变体，本地改成
 * 「带 `kind` 判别字段的 interface + 六个子接口」：ArkTS 没有 sealed 与智能类型收窄，
 * 调用方按 `mutation.kind` 分支后用 `as` 断言到具体接口，语义与上游 `when (mutation)` 等价。
 */

export const ReadStyleMutationKind = {
  IntValue: 'IntValue',
  FloatValue: 'FloatValue',
  BooleanValue: 'BooleanValue',
  StringValue: 'StringValue',
  ColorValue: 'ColorValue',
  Background: 'Background',
} as const;

/** 判别字段的取值类型（六个变体名之一）。 */
export type ReadStyleMutationKindValue =
  'IntValue' | 'FloatValue' | 'BooleanValue' | 'StringValue' | 'ColorValue' | 'Background';

/** 六个变体的公共父类型：只声明判别字段，具体载荷在子接口上。 */
export interface ReadStyleMutation {
  readonly kind: ReadStyleMutationKindValue;
}

export interface ReadStyleIntValue extends ReadStyleMutation {
  readonly kind: 'IntValue';
  readonly key: ReadStyleIntKey;
  readonly value: number;
}

export interface ReadStyleFloatValue extends ReadStyleMutation {
  readonly kind: 'FloatValue';
  readonly key: ReadStyleFloatKey;
  readonly value: number;
}

export interface ReadStyleBooleanValue extends ReadStyleMutation {
  readonly kind: 'BooleanValue';
  readonly key: ReadStyleBooleanKey;
  readonly value: boolean;
}

export interface ReadStyleStringValue extends ReadStyleMutation {
  readonly kind: 'StringValue';
  readonly key: ReadStyleStringKey;
  readonly value: string;
}

/** 上游 `ColorValue(key, value: Int)`：value 是 ARGB 整数，不是字符串。 */
export interface ReadStyleColorValue extends ReadStyleMutation {
  readonly kind: 'ColorValue';
  readonly key: ReadStyleColorKey;
  readonly value: number;
}

/** 上游 `Background(type, value)`：type 是背景类型序号，value 是背景字符串。 */
export interface ReadStyleBackground extends ReadStyleMutation {
  readonly kind: 'Background';
  readonly type: number;
  readonly value: string;
}

export enum ReadStyleIntKey {
  TextSize = 'TextSize',
  LineSpacing = 'LineSpacing',
  ParagraphSpacing = 'ParagraphSpacing',
  TextBold = 'TextBold',
  TitleMode = 'TitleMode',
  TitleBold = 'TitleBold',
  TitleLineSpacingExtra = 'TitleLineSpacingExtra',
  TitleLineSpacingSub = 'TitleLineSpacingSub',
  TitleSize = 'TitleSize',
  TitleTopSpacing = 'TitleTopSpacing',
  TitleBottomSpacing = 'TitleBottomSpacing',
  TitleSegType = 'TitleSegType',
  TitleSegDistance = 'TitleSegDistance',
  HeaderMode = 'HeaderMode',
  FooterMode = 'FooterMode',
  TipHeaderLeft = 'TipHeaderLeft',
  TipHeaderMiddle = 'TipHeaderMiddle',
  TipHeaderRight = 'TipHeaderRight',
  TipFooterLeft = 'TipFooterLeft',
  TipFooterMiddle = 'TipFooterMiddle',
  TipFooterRight = 'TipFooterRight',
  HeaderFontSize = 'HeaderFontSize',
  FooterFontSize = 'FooterFontSize',
  PageAnim = 'PageAnim',
  PageAnimSpeed = 'PageAnimSpeed',
  UnderlineHeight = 'UnderlineHeight',
  UnderlinePadding = 'UnderlinePadding',
  PaddingTop = 'PaddingTop',
  PaddingBottom = 'PaddingBottom',
  PaddingLeft = 'PaddingLeft',
  PaddingRight = 'PaddingRight',
  HeaderPaddingTop = 'HeaderPaddingTop',
  HeaderPaddingBottom = 'HeaderPaddingBottom',
  HeaderPaddingLeft = 'HeaderPaddingLeft',
  HeaderPaddingRight = 'HeaderPaddingRight',
  FooterPaddingTop = 'FooterPaddingTop',
  FooterPaddingBottom = 'FooterPaddingBottom',
  FooterPaddingLeft = 'FooterPaddingLeft',
  FooterPaddingRight = 'FooterPaddingRight',
  BgType = 'BgType',
  BgTypeNight = 'BgTypeNight',
  BgTypeEInk = 'BgTypeEInk',
  BgAlpha = 'BgAlpha',
}

export enum ReadStyleFloatKey {
  LetterSpacing = 'LetterSpacing',
  TitleSegScaling = 'TitleSegScaling',
  ShadowRadius = 'ShadowRadius',
  ShadowDx = 'ShadowDx',
  ShadowDy = 'ShadowDy',
  DottedBase = 'DottedBase',
  DottedRatio = 'DottedRatio',
}

export enum ReadStyleBooleanKey {
  TextItalic = 'TextItalic',
  TextShadow = 'TextShadow',
  TitleSizeRelative = 'TitleSizeRelative',
  Underline = 'Underline',
  DottedLine = 'DottedLine',
  UnderlineExtend = 'UnderlineExtend',
  ShowHeaderLine = 'ShowHeaderLine',
  ShowFooterLine = 'ShowFooterLine',
  ApplyHeaderStyle = 'ApplyHeaderStyle',
  StatusIconDark = 'StatusIconDark',
}

export enum ReadStyleStringKey {
  TextFont = 'TextFont',
  ParagraphIndent = 'ParagraphIndent',
  TitleFont = 'TitleFont',
  TitleSegFlag = 'TitleSegFlag',
  HeaderFont = 'HeaderFont',
  FooterFont = 'FooterFont',
  CustomTipHeaderLeft = 'CustomTipHeaderLeft',
  CustomTipHeaderMiddle = 'CustomTipHeaderMiddle',
  CustomTipHeaderRight = 'CustomTipHeaderRight',
  CustomTipFooterLeft = 'CustomTipFooterLeft',
  CustomTipFooterMiddle = 'CustomTipFooterMiddle',
  CustomTipFooterRight = 'CustomTipFooterRight',
  BgStr = 'BgStr',
  BgStrNight = 'BgStrNight',
  BgStrEInk = 'BgStrEInk',
  StyleName = 'StyleName',
}

export enum ReadStyleColorKey {
  Text = 'Text',
  TextAccent = 'TextAccent',
  Title = 'Title',
  TitleNight = 'TitleNight',
  TipHeader = 'TipHeader',
  TipHeaderNight = 'TipHeaderNight',
  TipFooter = 'TipFooter',
  TipFooterNight = 'TipFooterNight',
  TipDivider = 'TipDivider',
  Shadow = 'Shadow',
  Underline = 'Underline',
}
