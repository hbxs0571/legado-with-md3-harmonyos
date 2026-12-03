/**
 * 正文处理锚点/动作/样式与标记效果，逐条对齐上游
 * `legado-with-MD3/app/src/main/java/io/legado/app/domain/model/BookContentProcessModels.kt`。
 *
 * 落位说明：上游这四个类型在 `domain/model/`，本地此前散落在 `model/BookContentProcess.ets`
 * （`TextProcessAnchor` / `TextProcessAction`）与 `data/ReaderMarkingRepository.ets`
 * （样式编解码、`MarkingEffect.toStyle` 的等价逻辑）里。这里统一到一处，
 * `model/BookContentProcess.ets` 改为转出，避免同一份口径存在多份实现。
 *
 * 上游 `BookContentProcess` 实体本身在 `data/entities/BookContentProcess.kt`，
 * 不在本文件（本地对应物仍是 `model/BookContentProcess.ets` 的 `BookContentProcess`）。
 */

/**
 * 上游 `TextProcessAnchor`（`BookContentProcessModels.kt:6-13`）。
 *
 * `chapterPosition` 上游是 `Int? = null`。本地存量 anchorJson 里 `null` 与缺省两种都出现过
 * （`JSON.stringify` 对 null 与 undefined 的输出不同），因此类型上同时接受 `null` 与缺省，
 * 读取侧一律按「无位置」处理，避免存量数据被判为不合法。
 */
export interface TextProcessAnchor {
  chapterIndex: number;
  chapterPosition?: number | null;
  selectedText: string;
  contextBefore: string;
  contextAfter: string;
  normalizedTextHash: string;
}

/** 上游 `TextProcessAnchor(...)` 的默认值填充（`contextBefore` / `contextAfter` 默认空串）。 */
export function textProcessAnchor(chapterIndex: number, selectedText: string,
  normalizedTextHash: string, chapterPosition?: number, contextBefore: string = '',
  contextAfter: string = ''): TextProcessAnchor {
  return {
    chapterIndex: chapterIndex,
    chapterPosition: chapterPosition,
    selectedText: selectedText,
    contextBefore: contextBefore,
    contextAfter: contextAfter,
    normalizedTextHash: normalizedTextHash
  };
}

/** 上游 `TextProcessAction.TYPE_*`（`BookContentProcessModels.kt:22-30`）。 */
export const TEXT_PROCESS_TYPE_REPLACE: string = 'replace';
export const TEXT_PROCESS_TYPE_DELETE: string = 'delete';
export const TEXT_PROCESS_TYPE_INSERT_BEFORE: string = 'insert_before';
export const TEXT_PROCESS_TYPE_INSERT_AFTER: string = 'insert_after';
/** 用户划线/高亮标记：不改文本，样式由 styleJson 承载，文本仅供锚点定位。 */
export const TEXT_PROCESS_TYPE_MARK: string = 'mark';

/**
 * 上游 `TextProcessAction`（`BookContentProcessModels.kt:15-20`）。
 *
 * `replacement` / `text` 上游是 `String?`；本地存量 actionJson 里两者都写成 `null` 过
 * （`pages/ReaderPage.ets:8974` 的构造），所以类型上同时接受 `null` 与缺省。
 */
export interface TextProcessAction {
  type: string;
  replacement?: string | null;
  text?: string | null;
}

/** 上游 `TextProcessAction.replace(replacement)`。 */
export function textProcessActionReplace(replacement: string): TextProcessAction {
  return { type: TEXT_PROCESS_TYPE_REPLACE, replacement: replacement };
}

/** 上游 `TextProcessAction.delete()`。 */
export function textProcessActionDelete(): TextProcessAction {
  return { type: TEXT_PROCESS_TYPE_DELETE };
}

/**
 * 上游 `TextProcessStyle`（`BookContentProcessModels.kt:33-41`）。
 *
 * 上游是带默认值的 `data class`（`underlineMode = 0`、`underlineWidth = 1f`、`underlineOffset = 2f`），
 * ArkTS 接口不能带默认值，因此这三个字段在类型上可选、语义上按上游默认值解释；
 * `textProcessStyleDefault()` 给出显式默认值，`markingEffectToStyle()` 产出的对象也写全这三个字段。
 */
export interface TextProcessStyle {
  textColor?: number;
  bgColor?: number;
  underlineMode?: number;
  underlineColor?: number;
  underlineWidth?: number;
  underlineOffset?: number;
  underlineSvgPath?: string;
}

/** 上游 `TextProcessStyle()` 无参构造的三个默认值（`underlineMode` 0、`underlineWidth` 1、`underlineOffset` 2）。 */
export function textProcessStyleDefault(): TextProcessStyle {
  return { underlineMode: 0, underlineWidth: 1, underlineOffset: 2 };
}

/** 上游 `MarkingEffect` 枚举（顺序与 `MarkingEffect.entries` 一致）。 */
export type MarkingEffect = 'SOLID' | 'WAVE' | 'DASHED' | 'STRIKE' | 'HIGHLIGHT' | 'BG' | 'TEXT';

/** 上游 `MarkingEffect` 的七个取值（`BookContentProcessModels.kt:50`）。 */
export const MARKING_EFFECT_SOLID: MarkingEffect = 'SOLID';
export const MARKING_EFFECT_WAVE: MarkingEffect = 'WAVE';
export const MARKING_EFFECT_DASHED: MarkingEffect = 'DASHED';
export const MARKING_EFFECT_STRIKE: MarkingEffect = 'STRIKE';
export const MARKING_EFFECT_HIGHLIGHT: MarkingEffect = 'HIGHLIGHT';
export const MARKING_EFFECT_BG: MarkingEffect = 'BG';
export const MARKING_EFFECT_TEXT: MarkingEffect = 'TEXT';

/** 上游 `MarkingEffect.entries`。 */
export const MARKING_EFFECTS: MarkingEffect[] = [
  MARKING_EFFECT_SOLID, MARKING_EFFECT_WAVE, MARKING_EFFECT_DASHED, MARKING_EFFECT_STRIKE,
  MARKING_EFFECT_HIGHLIGHT, MARKING_EFFECT_BG, MARKING_EFFECT_TEXT
];

/** 上游 `MarkingEffect.DEFAULT_COLOR`（`0xFF63C37D.toInt()`，标记默认绿色）。 */
export const MARKING_DEFAULT_COLOR: number = 0xFF63C37D;

/**
 * 上游 `MarkingEffect.isUnderline`：是否属于下划线类效果（对应 `underlineMode != 0`）。
 * SOLID / WAVE / DASHED / STRIKE / HIGHLIGHT 为真，BG / TEXT 为假。
 */
export function markingEffectIsUnderline(effect: MarkingEffect): boolean {
  return effect === MARKING_EFFECT_SOLID || effect === MARKING_EFFECT_WAVE ||
    effect === MARKING_EFFECT_DASHED || effect === MARKING_EFFECT_STRIKE ||
    effect === MARKING_EFFECT_HIGHLIGHT;
}

/**
 * 上游 `MarkingEffect.toStyle(color)`（`BookContentProcessModels.kt:60-70`）：
 * 下划线/荧光/删除线用原色，背景色自动半透明（约 20% alpha）避免不透明背景盖住正文。
 */
export function markingEffectToStyle(effect: MarkingEffect, color: number): TextProcessStyle {
  if (effect === MARKING_EFFECT_WAVE) {
    return { underlineMode: 3, underlineColor: color, underlineWidth: 1, underlineOffset: 2 };
  }
  if (effect === MARKING_EFFECT_DASHED) {
    return { underlineMode: 2, underlineColor: color, underlineWidth: 1, underlineOffset: 2 };
  }
  if (effect === MARKING_EFFECT_STRIKE) {
    return { underlineMode: 6, underlineColor: color, underlineWidth: 1, underlineOffset: 2 };
  }
  if (effect === MARKING_EFFECT_HIGHLIGHT) {
    return { underlineMode: 7, underlineColor: color, underlineWidth: 1, underlineOffset: 2 };
  }
  if (effect === MARKING_EFFECT_BG) {
    // 与上游一致：背景色固定 0x33 alpha
    return { bgColor: (color & 0x00FFFFFF) | 0x33000000, underlineMode: 0, underlineWidth: 1, underlineOffset: 2 };
  }
  if (effect === MARKING_EFFECT_TEXT) {
    return { textColor: color, underlineMode: 0, underlineWidth: 1, underlineOffset: 2 };
  }
  // SOLID
  return { underlineMode: 1, underlineColor: color, underlineWidth: 1, underlineOffset: 2 };
}

/**
 * 上游 `MarkingEffect.fromStyle(style)`（`BookContentProcessModels.kt:77-86`）：
 * 按下划线模式反推效果，未知模式回退单实线；`bgColor` / `textColor` 分别对应 BG / TEXT。
 */
export function markingEffectFromStyle(style: TextProcessStyle | undefined): MarkingEffect {
  if (style === undefined) {
    return MARKING_EFFECT_SOLID;
  }
  const mode = style.underlineMode ?? 0;
  if (mode === 1) {
    return MARKING_EFFECT_SOLID;
  }
  if (mode === 3) {
    return MARKING_EFFECT_WAVE;
  }
  if (mode === 2) {
    return MARKING_EFFECT_DASHED;
  }
  if (mode === 6) {
    return MARKING_EFFECT_STRIKE;
  }
  if (mode === 7) {
    return MARKING_EFFECT_HIGHLIGHT;
  }
  if (style.bgColor !== undefined) {
    return MARKING_EFFECT_BG;
  }
  if (style.textColor !== undefined) {
    return MARKING_EFFECT_TEXT;
  }
  return MARKING_EFFECT_SOLID;
}

/**
 * 上游 `MarkingEffect.colorOf(style)`（`BookContentProcessModels.kt:89-95`）：
 * 下划线取线色，背景剥掉 alpha 取底色，字体取字色，都没有则默认绿。
 */
export function markingEffectColorOf(style: TextProcessStyle | undefined): number {
  if (style === undefined) {
    return MARKING_DEFAULT_COLOR;
  }
  if (style.underlineColor !== undefined) {
    return style.underlineColor;
  }
  if (style.bgColor !== undefined) {
    return (style.bgColor & 0x00FFFFFF) | 0xFF000000;
  }
  if (style.textColor !== undefined) {
    return style.textColor;
  }
  return MARKING_DEFAULT_COLOR;
}
