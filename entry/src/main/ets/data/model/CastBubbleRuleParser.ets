import { ReaderHighlightRule } from '../../model/ReaderHighlightRule';

/**
 * 把 `cast_characters.bubbleRuleJson` 解成一条高亮规则。
 *
 * 对齐上游 `CastCharacter.bubbleRule()`（`data/entities/CastCharacter.kt:61-63`）：
 * 那个字段存的是一条**只填了气泡那几栏**的 `HighlightRule` JSON
 * （bgImage / bgImageFit / bgImageScale / np* / manualNineSlice /
 * bgLengthOffsetLeft / bgLengthOffsetRight / bgColor），
 * 存成高亮规则的形状是为了让正文那一份 `toReaderStyle()` 直接吃它，
 * 所以 `pattern` 与 `targetScope` 不参与，**不能因为它们缺失就判这条规则无效**。
 *
 * 默认值与 `BackupRepository.toHighlightRule()` 保持同一套
 * （那份是按 `HighlightRule` 的构造默认值来的，见 `LegacyReaderStyleRangeMapper.kt:332-380`）。
 * 读坏了、不是对象、空串都返回 undefined（上游 `getOrNull()` 语义）。
 */
export function parseCastBubbleRule(json: string): ReaderHighlightRule | undefined {
  if (json === undefined || json === null || json.trim().length === 0) {
    return undefined;
  }
  let parsed: Object | null = null;
  try {
    parsed = JSON.parse(json) as Object;
  } catch (_) {
    return undefined;
  }
  if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
    return undefined;
  }
  const record = parsed as Record<string, Object>;
  const rule: ReaderHighlightRule = {
    // 气泡 JSON 里没有这两栏，给空值占位：它们不参与气泡渲染。
    id: '',
    name: '',
    pattern: '',
    sampleText: '',
    targetScope: 0,
    enabled: true,
    position: 0,
    textColor: readNullableNumber(record, 'textColor'),
    bgColor: readNullableNumber(record, 'bgColor'),
    underlineMode: readNumber(record, 'underlineMode', 0),
    underlineColor: readNullableNumber(record, 'underlineColor'),
    underlineWidth: readNumber(record, 'underlineWidth', 1),
    underlineOffset: readNumber(record, 'underlineOffset', 2),
    underlineSvgPath: readNullableString(record, 'underlineSvgPath'),
    bgImage: readNullableString(record, 'bgImage'),
    bgImageFit: readNumber(record, 'bgImageFit', 0),
    bgImageScale: readNumber(record, 'bgImageScale', 1),
    configName: readNullableString(record, 'configName'),
    fontPath: readNullableString(record, 'fontPath'),
    fontWeight: readNumber(record, 'fontWeight', 400),
    isItalic: readBoolean(record, 'isItalic', false),
    fontSizeOffset: readNumber(record, 'fontSizeOffset', 0),
    npLeft: readNumber(record, 'npLeft', 0.1),
    npRight: readNumber(record, 'npRight', 0.1),
    npTop: readNumber(record, 'npTop', 0.1),
    npBottom: readNumber(record, 'npBottom', 0.1),
    manualNineSlice: readBoolean(record, 'manualNineSlice', true),
    letterSpacingBefore: readNumber(record, 'letterSpacingBefore', 0),
    letterSpacingAfter: readNumber(record, 'letterSpacingAfter', 0),
    lineSpacingTop: readNumber(record, 'lineSpacingTop', 0),
    lineSpacingBottom: readNumber(record, 'lineSpacingBottom', 0),
    bgLengthOffsetLeft: readNumber(record, 'bgLengthOffsetLeft', 0),
    bgLengthOffsetRight: readNumber(record, 'bgLengthOffsetRight', 0),
    borderColor: readNullableNumber(record, 'borderColor'),
    borderWidth: readNumber(record, 'borderWidth', 1),
    borderRadius: readNumber(record, 'borderRadius', 4)
  };
  return rule;
}

function readNullableString(record: Record<string, Object>, key: string): string | null {
  const value = record[key];
  return typeof value === 'string' ? value : null;
}

function readNumber(record: Record<string, Object>, key: string, fallback: number): number {
  const value = record[key];
  return typeof value === 'number' && Number.isFinite(value) ? value : fallback;
}

function readNullableNumber(record: Record<string, Object>, key: string): number | null {
  const value = record[key];
  return typeof value === 'number' && Number.isFinite(value) ? value : null;
}

function readBoolean(record: Record<string, Object>, key: string, fallback: boolean): boolean {
  const value = record[key];
  return typeof value === 'boolean' ? value : fallback;
}
