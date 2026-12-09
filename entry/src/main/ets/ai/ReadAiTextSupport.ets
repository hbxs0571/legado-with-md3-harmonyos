/**
 * 阅读页 AI 文本处理的纯函数层，对齐上游
 * `ui/book/read/ReadAiDelegate.kt` 里不依赖 Compose 与阅读态的那一部分：
 * 选区上下文、正文归一化、改写要求拼接、参考章节召回、改写预设装载。
 *
 * 之所以单独成文件：这些函数全是「输入字符串 → 输出字符串」的纯逻辑，
 * 放进 ReaderPage 会与 12000 行 UI 混在一起没法单测；上游也是放在 delegate 里
 * 与 UI 解耦的（类注释原文：「自持 ReadAiUiState，与阅读态解耦」）。
 */

import { Context } from '@kit.AbilityKit';
import { AiPromptPreset } from '../model/AiAssistant';
import { AI_TASK_REWRITE_TEXT } from '../model/AiGeneration';
import { AiRepository } from '../data/repository/AiRepository';
import { md5Hex32 } from '../data/security/BackupCrypto';
import { AiRewritePresetUi, AiRewriteReferenceContext, emptyAiRewriteReferenceContext } from '../model/AiReadTextModels';
import { appContainer } from '../di/AppContainer';
import { Strings } from '../lib/Strings';

/** 上游 `AI_TEXT_CONTEXT_CHARS`：选区前后各取多少字作为上下文。 */
export const AI_TEXT_CONTEXT_CHARS: number = 1000;

/** 上游 `AI_REWRITE_REFERENCE_SCAN_CHAPTERS`：参考召回最多扫多少章。 */
export const AI_REWRITE_REFERENCE_SCAN_CHAPTERS: number = 80;

/** 上游 `AI_REWRITE_REFERENCE_MAX_EXCERPTS`：最多召回几段参考。 */
export const AI_REWRITE_REFERENCE_MAX_EXCERPTS: number = 6;

/** 上游 `AI_REWRITE_REFERENCE_EXCERPT_CHARS`：单段参考的最大字数。 */
export const AI_REWRITE_REFERENCE_EXCERPT_CHARS: number = 600;

/**
 * 上游 `extractAiRewriteReferenceTerms` 末尾的 `.take(6)`。
 * 数值恰好与 `AI_REWRITE_REFERENCE_MAX_EXCERPTS` 相同，但语义不同
 * （这里是「最多用几个词去找」，那里是「最多收几段参考」），故单列常量。
 */
const AI_REWRITE_REFERENCE_MAX_TERMS: number = 6;

/**
 * 上游 `extractAiRewriteReferenceTerms` 的停用词表。
 * 都是「出现了也指不出是谁/哪」的高频虚词，进参考召回只会把整章拉进来。
 */
const REFERENCE_STOP_WORDS: string[] = [
  '自己', '他们', '她们', '你们', '我们', '这个', '那个', '什么', '只是', '没有',
  '不是', '已经', '知道', '起来', '一下', '心里', '眼前', '声音', '时候', '突然',
  '微微', '终于', '如果', '因为', '所以', '但是', '然后', '似乎', '仿佛', '开始'
];

/** 上游 `extractAiRewriteReferenceTerms` 的两条正则：说话人动作 + 拉丁专名。 */
const TERM_PATTERN_SPEAKER: RegExp = /([\u4e00-\u9fa5]{2,4})(?:说|问|道|喊|叫|笑|答|叹|想|看|望|皱眉|点头|摇头)/g;
const TERM_PATTERN_LATIN: RegExp = /\b[A-Z][A-Za-z]{2,}\b/g;

/** 选区上下文：命中点前后各 1000 字。 */
export interface AiSelectionContext {
  contextBefore: string;
  contextAfter: string;
}

/** 一条参考召回结果（章号 + 标题 + 命中词 + 摘录）。 */
export interface AiReferenceChapter {
  chapterIndex: number;
  chapterTitle: string;
  content: string;
}

/**
 * 上游 `buildSelectionContext(content, selectedText, approximatePosition)`：
 * 在正文里找与近似位置最近的一次出现，取它前后各 1000 字。
 * 找不到（正文与选区对不上）时给空串对，让提示词里不带上下文而不是带错的上下文。
 */
export function buildSelectionContext(
  content: string,
  selectedText: string,
  approximatePosition: number
): AiSelectionContext {
  const empty: AiSelectionContext = { contextBefore: '', contextAfter: '' };
  // 上游 `if (content.isBlank()) return "" to ""`：全空白正文也当没有上下文。
  if (content.trim().length === 0 || selectedText.length === 0) {
    return empty;
  }
  const start = findClosestOccurrence(content, selectedText, approximatePosition);
  if (start < 0) {
    return empty;
  }
  const end = start + selectedText.length;
  const beforeFrom = Math.max(0, start - AI_TEXT_CONTEXT_CHARS);
  const afterTo = Math.min(content.length, end + AI_TEXT_CONTEXT_CHARS);
  const result: AiSelectionContext = {
    contextBefore: content.substring(beforeFrom, start),
    contextAfter: content.substring(end, afterTo)
  };
  return result;
}

/** 上游 `findClosestOccurrence`：逐个往后找，取与近似位置距离最近的那次（等距取先出现的）。 */
export function findClosestOccurrence(content: string, selectedText: string, approximatePosition: number): number {
  let match = content.indexOf(selectedText);
  if (match < 0) {
    return -1;
  }
  let closest = match;
  let closestDistance = Math.abs(match - approximatePosition);
  while (match >= 0) {
    const distance = Math.abs(match - approximatePosition);
    // 严格小于：等距时保留先出现的那次，与上游 `<` 一致。
    if (distance < closestDistance) {
      closest = match;
      closestDistance = distance;
    }
    match = content.indexOf(selectedText, match + 1);
  }
  return closest;
}

/**
 * 上游 `normalizeAiReplacementText(text)`：
 * 逐行去掉段首缩进再 trim，最后整体 trim。
 *
 * 上游把结果当作「正文处理」的锚点文本与替换文本一起比较 —— 缩进差异不该算作
 * 「AI 改了内容」，否则用户点确认时会看到「没有变化」却判成有变化。
 */
export function normalizeAiReplacementText(text: string, paragraphIndent: string): string {
  const lines = text.split(/\r?\n/);
  const normalized: string[] = [];
  for (let index = 0; index < lines.length; index++) {
    let line = lines[index];
    if (paragraphIndent.length > 0 && line.startsWith(paragraphIndent)) {
      line = line.substring(paragraphIndent.length);
    }
    normalized.push(line.trim());
  }
  return normalized.join('\n').trim();
}

/**
 * 上游 `buildAiRewriteInstruction(presetInstruction, temporaryInstruction)`：
 * 临时要求非空时追加到预设要求之后，两者之间留一句说明，让模型知道
 * 后者只对本次改写生效、不改预设本身。
 */
export function buildAiRewriteInstruction(presetInstruction: string, temporaryInstruction: string): string {
  const temporary = temporaryInstruction.trim();
  if (temporary.length === 0) {
    return presetInstruction;
  }
  return presetInstruction + '\n\nTemporary instruction for this rewrite only:\n' + temporary;
}

/** 上游 `buildAiRewriteSourceContentHash(text)` = `md5Encode(normalizeAiReplacementText(text))`。 */
export function buildAiRewriteSourceContentHash(text: string, paragraphIndent: string): string {
  return md5Hex32(normalizeAiReplacementText(text, paragraphIndent));
}

/**
 * 上游 `extractAiRewriteReferenceTerms(originalText)`：
 * 从选中文字里抽出最多 6 个「能指到具体人或具体物」的词，用来在别的章节里找参考。
 * 排序规则照抄：先按出现次数降序，次数相同按词本身升序（保证结果稳定）。
 */
export function extractAiRewriteReferenceTerms(originalText: string): string[] {
  const counts: Map<string, number> = new Map<string, number>();
  const addTerm = (raw: string): void => {
    const term = raw.trim();
    if (term.length < 2 || REFERENCE_STOP_WORDS.includes(term)) {
      return;
    }
    const current = counts.get(term);
    counts.set(term, current === undefined ? 1 : current + 1);
  };
  TERM_PATTERN_SPEAKER.lastIndex = 0;
  let speakerMatch = TERM_PATTERN_SPEAKER.exec(originalText);
  while (speakerMatch !== null) {
    addTerm(speakerMatch[1]);
    speakerMatch = TERM_PATTERN_SPEAKER.exec(originalText);
  }
  TERM_PATTERN_LATIN.lastIndex = 0;
  let latinMatch = TERM_PATTERN_LATIN.exec(originalText);
  while (latinMatch !== null) {
    addTerm(latinMatch[0]);
    latinMatch = TERM_PATTERN_LATIN.exec(originalText);
  }
  const terms: string[] = Array.from(counts.keys());
  terms.sort((left: string, right: string): number => {
    const leftCount = counts.get(left) ?? 0;
    const rightCount = counts.get(right) ?? 0;
    if (leftCount !== rightCount) {
      return rightCount - leftCount;
    }
    return left < right ? -1 : (left > right ? 1 : 0);
  });
  return terms.slice(0, AI_REWRITE_REFERENCE_MAX_TERMS);
}

/** 上游 `extractAiRewriteReferenceExcerpt(content, term)`：命中段前后各一段拼起来。 */
export function extractAiRewriteReferenceExcerpt(content: string, term: string): string {
  const paragraphs: string[] = [];
  const rawLines = content.split(/\r?\n/);
  for (let index = 0; index < rawLines.length; index++) {
    const line = rawLines[index].trim();
    if (line.length > 0) {
      paragraphs.push(line);
    }
  }
  let hitIndex = -1;
  for (let index = 0; index < paragraphs.length; index++) {
    if (paragraphs[index].includes(term)) {
      hitIndex = index;
      break;
    }
  }
  if (hitIndex < 0) {
    return trimAiRewriteReferenceExcerpt(content, term);
  }
  const start = Math.max(0, hitIndex - 1);
  const end = Math.min(paragraphs.length, hitIndex + 2);
  const joined = paragraphs.slice(start, end).join('\n');
  return trimAiRewriteReferenceExcerpt(joined, term);
}

/** 上游 `trimAiRewriteReferenceExcerpt(text, term)`：超长时以命中词为心取 600 字。 */
export function trimAiRewriteReferenceExcerpt(text: string, term: string): string {
  const trimmed = text.trim();
  if (trimmed.length <= AI_REWRITE_REFERENCE_EXCERPT_CHARS) {
    return trimmed;
  }
  // 上游 `text.indexOf(term).takeIf { it >= 0 } ?: 0`：找不到就当作命中在 0，
  // 然后以命中点为心取 600 字、末尾夹紧到文本长度 —— 没有「回退到末尾」那一步。
  const rawIndex = trimmed.indexOf(term);
  const hit = rawIndex < 0 ? 0 : rawIndex;
  const half = Math.floor(AI_REWRITE_REFERENCE_EXCERPT_CHARS / 2);
  const start = Math.max(0, hit - half);
  const end = Math.min(start + AI_REWRITE_REFERENCE_EXCERPT_CHARS, trimmed.length);
  return trimmed.substring(start, end).trim();
}

/**
 * 上游 `buildAiRewriteReferenceContext(request)`：
 * 按章距由近到远扫最多 80 章，每章找一个命中词，凑够 6 段就停。
 *
 * 参数 `chapters` 是「除当前章以外的候选章节（已带正文）」。上游在函数里现取
 * `BookHelp.getContent`，本地正文读取是异步且可能触网，所以由调用方先筛好再传进来 ——
 * 调用方只在需要参考时才读，避免每次划词都去碰磁盘。
 */
export function buildAiRewriteReferenceContext(
  originalText: string,
  currentChapterIndex: number,
  chapters: AiReferenceChapter[]
): AiRewriteReferenceContext {
  const empty = emptyAiRewriteReferenceContext();
  const terms = extractAiRewriteReferenceTerms(originalText);
  if (terms.length === 0) {
    return empty;
  }
  const ordered = chapters.slice();
  ordered.sort((left: AiReferenceChapter, right: AiReferenceChapter): number => {
    const leftDistance = Math.abs(left.chapterIndex - currentChapterIndex);
    const rightDistance = Math.abs(right.chapterIndex - currentChapterIndex);
    if (leftDistance !== rightDistance) {
      return leftDistance - rightDistance;
    }
    return left.chapterIndex - right.chapterIndex;
  });
  const excerpts: string[] = [];
  for (let index = 0; index < ordered.length; index++) {
    const chapter = ordered[index];
    if (chapter.chapterIndex === currentChapterIndex) {
      continue;
    }
    let matchedTerm = '';
    for (let termIndex = 0; termIndex < terms.length; termIndex++) {
      const term = terms[termIndex];
      if (chapter.chapterTitle.includes(term) || chapter.content.includes(term)) {
        matchedTerm = term;
        break;
      }
    }
    if (matchedTerm.length === 0) {
      continue;
    }
    const excerpt = extractAiRewriteReferenceExcerpt(chapter.content, matchedTerm);
    if (excerpt.length === 0) {
      continue;
    }
    let block = 'Chapter ' + (chapter.chapterIndex + 1);
    if (chapter.chapterTitle.length > 0) {
      block += ': ' + chapter.chapterTitle;
    }
    block += '\nKeyword: ' + matchedTerm + '\n' + excerpt;
    excerpts.push(block);
    if (excerpts.length >= AI_REWRITE_REFERENCE_MAX_EXCERPTS) {
      break;
    }
  }
  const result: AiRewriteReferenceContext = {
    text: excerpts.join('\n\n---\n\n'),
    count: excerpts.length
  };
  return result;
}

/**
 * 上游 `loadAiRewritePresets()`：库里一条改写预设都没有时先写三条内置默认，
 * 再取启用的那些。三条默认的 id 与文案逐字照抄上游
 * （`values-zh-rCN/strings.xml:2333-2338`），`builtIn` 由 id 前缀 `default_` 判定。
 *
 * 为什么是函数不是模块级常量：模块级常量在 import 期求值，那一刻
 * `setAppContext` 还没执行（`EntryAbility.onCreate` 才调），`Strings.get` 会抛
 * 「AppContext 尚未初始化」——真机表现为启动即崩。上游这三是 `fun` 里的局部量，
 * 调用时才取资源，改成函数与上游时序一致。
 *
 * 导出给单测：`ohosTest` 里要断言三条默认预设的 id 与文案照抄上游，
 * 只能通过调用它取值（模块级常量那种形态已不可用）。
 */
export function buildAiRewriteDefaultPresets(): AiRewritePresetUi[] {
  return [
    {
      id: 'default_polish',
      name: Strings.get('ai_rewrite_preset_polish_name'),
      instruction: Strings.get('ai_rewrite_preset_polish_instruction')
    },
    {
      id: 'default_concise',
      name: Strings.get('ai_rewrite_preset_concise_name'),
      instruction: Strings.get('ai_rewrite_preset_concise_instruction')
    },
    {
      id: 'default_dialogue',
      name: Strings.get('ai_rewrite_preset_dialogue_name'),
      instruction: Strings.get('ai_rewrite_preset_dialogue_instruction')
    }
  ];
}

/** 把实体转成 UI 用的三字段。 */
function toAiRewritePresetUi(preset: AiPromptPreset): AiRewritePresetUi {
  const item: AiRewritePresetUi = {
    id: preset.id,
    name: preset.name,
    instruction: preset.instruction
  };
  return item;
}

/** 上游 `loadAiRewritePresets()` 的本地落地。 */
export async function loadAiRewritePresets(context: Context): Promise<AiRewritePresetUi[]> {
  const existing = await appContainer().ai.countPromptPresets(context, AI_TASK_REWRITE_TEXT);
  if (existing === 0) {
    const now = Date.now();
    const defaults = buildAiRewriteDefaultPresets();
    const seeds: AiPromptPreset[] = [];
    for (let index = 0; index < defaults.length; index++) {
      const ui = defaults[index];
      const seed: AiPromptPreset = {
        id: ui.id,
        taskType: AI_TASK_REWRITE_TEXT,
        name: ui.name,
        instruction: ui.instruction,
        enabled: true,
        builtIn: true,
        sortNumber: index,
        createdAt: now,
        updatedAt: now
      };
      seeds.push(seed);
    }
    await appContainer().ai.savePromptPresets(context, seeds);
  }
  const rows = await appContainer().ai.loadEnabledPromptPresets(context, AI_TASK_REWRITE_TEXT);
  const result: AiRewritePresetUi[] = [];
  for (let index = 0; index < rows.length; index++) {
    result.push(toAiRewritePresetUi(rows[index]));
  }
  return result;
}

/**
 * 上游 `aiErrorMessage(error)`：只有「未配置模型」这一类错误翻成中文提示，
 * 其余原样透出，避免把真实错误藏起来。
 */
export function aiErrorMessage(error: Object): string {
  const message = error instanceof Error ? error.message : String(error);
  if (message.toLowerCase().includes('no ai model configured')) {
    return Strings.get('ai_model_not_configured');
  }
  return message;
}
