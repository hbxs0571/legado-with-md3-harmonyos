import { BookSource } from '../../model/BookSource';
import { BookSourceCodec } from '../codec/BookSourceCodec';

/** 导入解析结果。skipped 记录无法解析成合法条目的数量，供界面如实反馈。 */
export interface BookSourceImportParse {
  rules: BookSource[];
  skipped: number;
}

/**
 * 解析 bookSource.json，与上游 Restore.kt 的 fileToListT<BookSource> 对齐。
 *
 * 只保留数组与单对象两种文本分支：本地没有网络能力，也没有把 URI 传进来的入口。
 * 上游 33 个字段逐列落库（批1 结构对齐后不再有 sourceJson 折叠列）：六个 rule 字段
 * 由 codec 转成 JSON 文本存列（等价于上游 `BookSource.Converters` 的 `GSON.toJson`），
 * 其余标量逐字段落列。未知字段在 rule 文本里原样保留，不丢。
 */
export class BookSourceImporter {
  static parse(text: string): BookSourceImportParse {
    const trimmed = text.trim();
    if (trimmed.length === 0) {
      return { rules: [], skipped: 0 };
    }
    try {
      if (trimmed.startsWith('[')) {
        const rules: BookSource[] = [];
        let skipped = 0;
        const rawItems: string[] = BookSourceImporter.splitArray(trimmed);
        rawItems.forEach((itemText: string) => {
          const rule = BookSourceCodec.parse(itemText);
          if (rule === null) {
            skipped += 1;
          } else {
            rules.push(rule);
          }
        });
        return { rules: rules, skipped: skipped };
      }
      if (trimmed.startsWith('{')) {
        const rule = BookSourceCodec.parse(trimmed);
        if (rule === null) {
          return { rules: [], skipped: 1 };
        }
        return { rules: [rule], skipped: 0 };
      }
    } catch (_) {
      // 落到下面统一按「格式不可识别」处理。
    }
    return { rules: [], skipped: 1 };
  }

  /**
   * 把顶层数组拆成每个元素的原文，逐条交给 codec 解析。
   * 这样单条坏数据只影响它自己（对齐上游 runCatching 的逐条语义），不会让整个文件解析失败。
   */
  private static splitArray(text: string): string[] {
    const result: string[] = [];
    let depth = 0;
    let inString = false;
    let escaped = false;
    let start = -1;
    // 从下标 1 起跳过外层 '['：外层括号若参与 depth 计数，会让所有顶层元素都落在 depth>0，
    // 直到最外层 ']' 才 push，导致标准数组只被拆成 1 条（上游 GSON.fromJsonArray 逐条解析）。
    for (let index = 1; index < text.length; index++) {
      const ch = text.charAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch === '\\') {
          escaped = true;
        } else if (ch === '"') {
          inString = false;
        }
        continue;
      }
      if (ch === '"') {
        inString = true;
        continue;
      }
      if (ch === '{' || ch === '[') {
        if (depth === 0) { start = index; }
        depth += 1;
        continue;
      }
      if (ch === '}' || ch === ']') {
        depth -= 1;
        if (depth === 0 && start >= 0) {
          result.push(text.substring(start, index + 1));
          start = -1;
        }
      }
    }
    return result;
  }
}
