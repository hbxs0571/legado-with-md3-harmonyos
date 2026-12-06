/**
 * 朗读缓存的「文件名 → 分片文字」索引，对应上游 `service/HttpReadAloudService.kt:1257-1300`
 * 的 `writeTextIndexEntry` / `buildIndexJson` 与 `ui/book/readaloud/cache/TtsCacheViewModel.kt:128-146`
 * 的 `loadTextIndex` / `removeFromTextIndex`。
 *
 * 为什么需要这一层：缓存管理页要显示「这个音频合成的是哪段话」。上游把分片文字写进
 * `httpTTS/tts_cache_index.json`，页面按文件名（去扩展名）去查；本地原先没有索引，
 * 页面只能退化成显示文件名 —— 那是缺实现，不是平台边界。
 *
 * 与上游逐条对齐：
 * 1. 索引文件位置：上游 `externalCacheDir/httpTTS/tts_cache_index.json`；本地缓存直接落在
 *    `cacheDir` 下（`HttpTtsPlayer.CACHE_PREFIXES` 的三个前缀），所以索引也放 `cacheDir`。
 * 2. 单条文字上限 200 字符，超出截断加「…」（上游 `:1271`）。
 * 3. 索引总条数上限 2000，超出保留最后 2000 条（上游 `:1273-1281`）。
 * 4. JSON 用上游同一套手写序列化（`buildIndexJson`），不是 `JSON.stringify` ——
 *    键序与转义规则（`\\` → `\\\\`、`"` → `\"`、`\n` → `\\n`）必须一致，
 *    否则页面读旧文件时解析不出来。
 * 5. 读索引用正则 `"([^"]+)":"([^"]*)"` 逐条扫（上游 `loadTextIndex` 同款），
 *    这样即使文件被写过一半也能读出已完整的条目。
 */
import { fileIo as fs } from '@kit.CoreFileKit';
import { Context } from '@kit.AbilityKit';

/** 索引文件名（上游 `"tts_cache_index.json"`）。 */
const INDEX_FILE_NAME: string = 'tts_cache_index.json';
/** 单条文字上限：上游 `if (text.length > 200) text.substring(0, 200) + "…"`。 */
const MAX_TEXT_LENGTH: number = 200;
/** 索引条数上限：上游 `if (index.size > 2000) ... takeLast(2000)`。 */
const MAX_ENTRIES: number = 2000;
/** 读索引的正则，与上游 `Regex("\"([^\"]+)\":\"([^\"]*)\"")` 同款。 */
const ENTRY_PATTERN: RegExp = /"([^"]+)":"([^"]*)"/g;

export class TtsCacheTextIndex {
  private static indexPath(context: Context): string {
    return `${context.cacheDir}/${INDEX_FILE_NAME}`;
  }

  /** 读整份索引。文件不存在、读失败、解析失败都返回空表（上游同样吞掉异常）。 */
  static load(context: Context): Map<string, string> {
    const index: Map<string, string> = new Map<string, string>();
    const path: string = TtsCacheTextIndex.indexPath(context);
    try {
      if (!fs.accessSync(path)) {
        return index;
      }
      const json: string = fs.readTextSync(path);
      // 全局正则有 lastIndex 状态，每次用新的实例避免跨调用串味。
      const pattern: RegExp = new RegExp(ENTRY_PATTERN.source, 'g');
      let match: RegExpExecArray | null = pattern.exec(json);
      while (match !== null) {
        const key: string = match[1];
        index.set(key, TtsCacheTextIndex.unescape(match[2]));
        match = pattern.exec(json);
      }
    } catch (error) {
      return new Map<string, string>();
    }
    return index;
  }

  /**
   * 写入一条：`fileName` 是不带扩展名的缓存文件名（与页面查表口径一致）。
   * 上游在合成成功后调用，失败只记日志不外抛。
   */
  static put(context: Context, fileName: string, text: string): void {
    if (fileName.length === 0 || text.length === 0) {
      return;
    }
    try {
      const index: Map<string, string> = TtsCacheTextIndex.load(context);
      index.set(fileName, TtsCacheTextIndex.shorten(text));
      TtsCacheTextIndex.write(context, TtsCacheTextIndex.trim(index));
    } catch (error) {
      console.warn(`[TtsCacheTextIndex] 写索引失败：`
        + `${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 删一条（上游 `removeFromTextIndex`，缓存文件被删时同步清索引）。 */
  static remove(context: Context, fileName: string): void {
    if (fileName.length === 0) {
      return;
    }
    try {
      const index: Map<string, string> = TtsCacheTextIndex.load(context);
      if (!index.has(fileName)) {
        return;
      }
      index.delete(fileName);
      TtsCacheTextIndex.write(context, index);
    } catch (error) {
      console.warn(`[TtsCacheTextIndex] 删索引失败：`
        + `${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 整份删掉（上游 `clearAll` 里 `textIndexFile?.delete()`）。 */
  static clear(context: Context): void {
    const path: string = TtsCacheTextIndex.indexPath(context);
    try {
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (error) {
      console.warn(`[TtsCacheTextIndex] 清索引失败：`
        + `${error instanceof Error ? error.message : String(error)}`);
    }
  }

  /** 上游 `writeTextIndexEntry` 的 `shortText`。 */
  private static shorten(text: string): string {
    return text.length > MAX_TEXT_LENGTH ? `${text.substring(0, MAX_TEXT_LENGTH)}…` : text;
  }

  /** 上游 `takeLast(2000)`：超出上限时丢掉最早写入的条目（Map 保持插入序）。 */
  private static trim(index: Map<string, string>): Map<string, string> {
    if (index.size <= MAX_ENTRIES) {
      return index;
    }
    const keys: string[] = Array.from(index.keys());
    const trimmed: Map<string, string> = new Map<string, string>();
    for (let i = keys.length - MAX_ENTRIES; i < keys.length; i++) {
      const key: string = keys[i];
      const value: string | undefined = index.get(key);
      if (value !== undefined) {
        trimmed.set(key, value);
      }
    }
    return trimmed;
  }

  private static write(context: Context, index: Map<string, string>): void {
    const path: string = TtsCacheTextIndex.indexPath(context);
    // 上游 `file.writeText(json)` 是「截断重写」；本地用 CREATE|TRUNC 打开再写，
    // 写完必须 closeSync —— 不关句柄时下一次 openSync 在同一进程内会拿到旧内容。
    const file: fs.File = fs.openSync(path,
      fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(file.fd, TtsCacheTextIndex.serialize(index));
    } finally {
      fs.closeSync(file);
    }
  }

  /** 上游 `buildIndexJson`：手写序列化，逐条转义。 */
  private static serialize(index: Map<string, string>): string {
    const parts: string[] = [];
    index.forEach((value: string, key: string): void => {
      parts.push(`"${key}":"${TtsCacheTextIndex.escape(value)}"`);
    });
    return `{${parts.join(',')}}`;
  }

  /** 上游写侧 `replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n")`。 */
  private static escape(value: string): string {
    return value.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n');
  }

  /** 上游读侧 `replace("\\n", "\n").replace("\\\"", "\"").replace("\\\\", "\\")`，顺序不能换。 */
  private static unescape(value: string): string {
    return value.replace(/\\n/g, '\n').replace(/\\"/g, '"').replace(/\\\\/g, '\\');
  }
}
