/**
 * 目录规则预览的扫描引擎（对齐上游 `TxtTocRulePreviewViewModel.analyzeWithPattern`）。
 *
 * 预览页要把几十条规则各自扫一遍全书，一本几 MB 的 TXT 逐条扫下来是几千万次正则调用，
 * 放主线程上必被 watchdog 判成 THREAD_BLOCK_6S。所以整段扫描丢进 taskpool：
 * 主线程只递文件路径、编码和规则列表，worker 自己读文件、解码、扫完再把每条的
 * 章数与前 500 章样本一次性交回来——正文不进任务参数，避免把整本字符串跨线程搬运。
 */
import { taskpool } from '@kit.ArkTS';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { TaskHandle, TaskCancelledError } from '../../lib/TaskHandle';

/** 一条规则的预览结果：`totalCount` 全书命中数，`chapterTitles` 前 N 条样本。 */
export interface TocRulePreviewCount {
  totalCount: number;
  chapterTitles: string[];
}

/**
 * worker 侧：读整本 → 逐条规则扫。
 *
 * `@Concurrent` 只能引用 import 进来的变量或函数内的局部变量，所以读文件、解码、
 * 正则前缀转换、逐块匹配全写在本函数体内，不拆模块级辅助函数。
 */
@Concurrent
export function scanTocPreviewInWorker(path: string, encoding: string, patterns: string[],
  limit: number): TocRulePreviewCount[] {
  const results: TocRulePreviewCount[] = [];
  for (let ruleIndex = 0; ruleIndex < patterns.length; ruleIndex++) {
    results.push({ totalCount: 0, chapterTitles: [] });
  }
  // 编码只有书级一个值：上游 `analyzeWithPattern` 取 `book.fileCharset()`
  // （`Book.kt:193-195` 的 `charset(charset ?: "UTF-8")`，即 `Charset.forName(name)`，单一编码），
  // 没有候选回退。名字非法时上游在 `runCatching` 里整体失败、章数记 0，这里同样直接返回空结果。
  const charsetName: string = encoding.length > 0 ? encoding : 'UTF-8';
  let decoder: util.TextDecoder | undefined = undefined;
  try {
    decoder = util.TextDecoder.create(charsetName, { ignoreBOM: true });
  } catch (error) {
    console.error(`[TocRulePreviewEngine] 无法按编码 ${charsetName} 解码: ${error}`);
    decoder = undefined;
  }
  if (decoder === undefined) {
    return results;
  }
  const activeDecoder = decoder;

  // 上游 `analyzeWithPattern`（TxtTocRulePreviewViewModel.kt:230-273）逐条规则各扫一遍全书：
  //   `bufferSize = 512000`；先读 3 字节判 `Utf8BomUtils.hasBom`（EF BB BF），有 BOM 则 bufferStart = 0；
  //   每轮读 `bufferSize - bufferStart` 字节，读满时回溯到最后一个 `\n` 切块，
  //   剩余字节搬到 buffer 头部留给下一轮，因此跨块的行不会被切断。
  // ArkTS 的 `fileIo.readSync` 的 `options.offset` 是**文件读取起点**而不是写进 buffer 的偏移，
  // 所以这里读进临时 buffer 再 `set()` 到目标位置，语义与 Java 的 `bis.read(buffer, bufferStart, len)` 一致。
  const bufferSize: number = 512000;
  const blank: number = 0x0a;

  for (let ruleIndex = 0; ruleIndex < patterns.length; ruleIndex++) {
    const source = (patterns[ruleIndex] ?? '').trim();
    if (source.length === 0) {
      continue;
    }
    // 与 `TxtTocRuleRepository.compileRegex` 同口径：把 Java 风格的 `(?i)(?m)(?im)`
    // 前缀转成 JS flags；正则写坏时跳过该条，按 0 章处理（上游
    // `PatternSyntaxException` 同样只给 totalCount = 0）。
    const inline = /^\(\?([ims]+)\)/.exec(source);
    let body = source;
    let flags = 'm';
    if (inline !== null) {
      const requested = inline[1] ?? '';
      body = source.substring(inline[0].length);
      for (let flagIndex = 0; flagIndex < requested.length; flagIndex++) {
        const flag = requested.charAt(flagIndex);
        if (!flags.includes(flag)) {
          flags += flag;
        }
      }
    }
    let regex: RegExp | undefined = undefined;
    try {
      // 上游用 `Regex(chapterRule, RegexOption.MULTILINE)` + `findAll`，等价于这里带 m 的全局匹配。
      regex = new RegExp(body, flags.includes('g') ? flags : flags + 'g');
    } catch (error) {
      regex = undefined;
    }
    if (regex === undefined) {
      continue;
    }
    const matcher = regex;
    const titles: string[] = [];
    let totalCount = 0;
    try {
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      try {
        const buffer = new Uint8Array(bufferSize);
        let bufferStart = 3;
        const head = new ArrayBuffer(3);
        const headLength = fileIo.readSync(file.fd, head);
        const headBytes = new Uint8Array(head);
        if (headLength === 3 && headBytes[0] === 0xef && headBytes[1] === 0xbb && headBytes[2] === 0xbf) {
          bufferStart = 0;
        } else {
          // 不是 BOM：把这 3 字节当作正文头部搬进 buffer。
          buffer.set(headBytes.subarray(0, headLength), 0);
        }
        let length = 0;
        while (true) {
          const want = bufferSize - bufferStart;
          if (want <= 0) {
            break;
          }
          const chunk = new ArrayBuffer(want);
          length = fileIo.readSync(file.fd, chunk);
          if (length <= 0) {
            break;
          }
          buffer.set(new Uint8Array(chunk).subarray(0, length), bufferStart);
          let end = bufferStart + length;
          if (end === bufferSize) {
            // 回溯到最后一个换行，保证跨块的行不被切断。
            const floor = Math.max(0, bufferStart + length - 4096);
            for (let index = bufferStart + length - 1; index >= floor; index--) {
              if (buffer[index] === blank) {
                end = index;
                break;
              }
            }
          }
          const blockContent = activeDecoder.decodeToString(buffer.subarray(0, end));
          // 剩余字节搬到 buffer 头部，bufferStart 记下已搬的字节数。
          buffer.copyWithin(0, end, bufferStart + length);
          bufferStart = bufferStart + length - end;
          matcher.lastIndex = 0;
          let found = matcher.exec(blockContent);
          while (found !== null) {
            totalCount += 1;
            if (titles.length < limit) {
              titles.push(found[0]);
            }
            if (found[0].length === 0) {
              // 零宽匹配防死循环。
              matcher.lastIndex += 1;
            }
            if (matcher.lastIndex > blockContent.length) {
              break;
            }
            found = matcher.exec(blockContent);
          }
        }
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      // 读文件失败按 0 章处理，与上游 `runCatching` 包住整个读取过程一致。
      results[ruleIndex] = { totalCount: 0, chapterTitles: [] };
      continue;
    }
    results[ruleIndex] = { totalCount: totalCount, chapterTitles: titles };
  }
  return results;
}

export class TocRulePreviewEngine {
  /** 单条规则最多收多少章样本，与上游 `chapters.size < 500` 一致。 */
  static readonly chapterSampleLimit: number = 500;

  /**
   * 在 worker 线程里把每条规则的章数与样本一次算完。
   *
   * 失败时返回空数组，调用方据此把卡片显示成 0 章，不会一直转圈。
   */
  /**
   * 当前在跑的扫描任务。上游 `computeChaptersLazy` 用 `lazyComputeJob?.cancel()` 取消上一轮，
   * 这里对应地把 taskpool 任务留住，新一轮起来前先 `cancelActive()`。
   */
  private static activeHandle: TaskHandle<TocRulePreviewCount[]> | undefined = undefined;

  /** 取消正在跑的扫描（对齐上游 `lazyComputeJob?.cancel()`）。没有任务时是空操作。 */
  static cancelActive(): void {
    const running = TocRulePreviewEngine.activeHandle;
    if (running === undefined) {
      return;
    }
    TocRulePreviewEngine.activeHandle = undefined;
    running.cancel();
  }

  static async scan(path: string, encoding: string, patterns: string[]): Promise<TocRulePreviewCount[]> {
    if (path.length === 0 || patterns.length === 0) {
      return [];
    }
    const task = new taskpool.Task(scanTocPreviewInWorker, path, encoding, patterns,
      TocRulePreviewEngine.chapterSampleLimit);
    const handle = TaskHandle.start<TocRulePreviewCount[]>(task);
    TocRulePreviewEngine.activeHandle = handle;
    try {
      return await handle.await();
    } catch (error) {
      // 被 cancelActive() 取消时按「没有结果」返回，调用方靠自己的序号判断要不要丢弃，
      // 不会把空数组当成 0 章写回（对齐上游协程取消不当作错误）。
      if (error instanceof TaskCancelledError) {
        console.info('[TocRulePreviewEngine] 目录规则预览扫描已取消');
        return [];
      }
      console.info(`[TocRulePreviewEngine] 目录规则预览扫描未完成: ${error}`);
      return [];
    } finally {
      // 只有还是自己这一轮时才清空，避免把后起任务的引用擦掉。
      if (TocRulePreviewEngine.activeHandle === handle) {
        TocRulePreviewEngine.activeHandle = undefined;
      }
    }
  }
}
