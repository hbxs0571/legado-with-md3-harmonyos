/**
 * `TranslationCacheGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/TranslationCacheRepositoryImpl.kt`（192 行）。
 *
 * 缓存布局（逐条照上游）：
 * - 译文整章：`<book_cache>/<书目录>/<章节文件名>.<目标语言>.nb`
 * - 分块缓存：`<book_cache>/<书目录>/<章节文件名>.<目标语言>.chunks.jsonl`（每行一条 JSON）
 * 其中章节文件名是上游 `BookChapter.getFileName()` 去掉 `.nb` 后缀，即 `%05d-<标题md5>`。
 */

import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Context } from '@kit.AbilityKit';
import { TranslationCacheGateway } from '../../domain/gateway/TranslationCacheGateway';
import { TranslationCache } from '../../domain/model/TranslationCache';
import { Book, BookChapter } from '../../model/Book';
import { md5Hex32 } from '../../data/security/BackupCrypto';
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { appContext } from '../AppContext';

/** 上游 `BookChapter.getFileName()` 去掉 `.nb`：`%05d-<标题md5>`。 */
function chapterFileStem(chapter: BookChapter): string {
  const indexText: string = chapter.index.toString().padStart(5, '0');
  return `${indexText}-${md5Hex32(chapter.title)}`;
}

/** 译文缓存文件名。 */
function translationFileName(chapter: BookChapter, targetLanguage: string): string {
  return `${chapterFileStem(chapter)}.${targetLanguage}.nb`;
}

/** 分块缓存文件名。 */
function chunkFileName(chapter: BookChapter, targetLanguage: string): string {
  return `${chapterFileStem(chapter)}.${targetLanguage}.chunks.jsonl`;
}

/** 目录不存在就建（对应上游 `parentFile?.mkdirs()`）。 */
function ensureDir(dir: string): void {
  try {
    if (!fileIo.accessSync(dir)) {
      fileIo.mkdirSync(dir, true);
    }
  } catch (error) {
    // 目录已存在或被并发创建：交给后续写入报真实错误。
  }
}

/** 读整个文本文件，不存在返回 undefined。 */
function readTextFile(path: string): string | undefined {
  try {
    if (!fileIo.accessSync(path)) {
      return undefined;
    }
    return fileIo.readTextSync(path);
  } catch (error) {
    return undefined;
  }
}

/** 覆盖写文本文件（对应上游 `File.writeText`）。 */
function writeTextFile(path: string, content: string): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
  try {
    fileIo.writeSync(file.fd, content);
  } finally {
    fileIo.closeSync(file);
  }
}

/** 追加写文本文件（对应上游 `File.appendText`）。 */
function appendTextFile(path: string, content: string): void {
  const file = fileIo.openSync(path,
    fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.APPEND);
  try {
    fileIo.writeSync(file.fd, content);
  } finally {
    fileIo.closeSync(file);
  }
}

export class TranslationCacheGatewayImpl implements TranslationCacheGateway {
  /** 上游 `BookHelp.cachePath/<book.getFolderName()>`：本地等价物是 `OnlineBookService.cacheDirOf`。 */
  private bookFolder(book: Book): string {
    return OnlineBookService.cacheDirOf(appContext(), book);
  }

  /** 上游 `getCacheFile`。 */
  getCacheFile(book: Book, bookChapter: BookChapter, targetLanguage: string): string {
    return `${this.bookFolder(book)}/${translationFileName(bookChapter, targetLanguage)}`;
  }

  /** 上游 `private getChunkFile`。 */
  private getChunkFile(book: Book, bookChapter: BookChapter, targetLanguage: string): string {
    return `${this.bookFolder(book)}/${chunkFileName(bookChapter, targetLanguage)}`;
  }

  /** 上游 `readTranslation`：文件不存在或内容为空都返回 null。 */
  async readTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<string | undefined> {
    const content: string | undefined = readTextFile(this.getCacheFile(book, bookChapter, targetLanguage));
    if (content === undefined || content.length === 0) {
      return undefined;
    }
    return content;
  }

  /** 上游 `writeTranslation`。 */
  async writeTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string,
    content: string): Promise<void> {
    const path: string = this.getCacheFile(book, bookChapter, targetLanguage);
    ensureDir(this.bookFolder(book));
    writeTextFile(path, content);
  }

  /** 上游 `deleteTranslation`：删整章译文，并连带清掉该章的分块缓存。 */
  async deleteTranslation(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<void> {
    const path: string = this.getCacheFile(book, bookChapter, targetLanguage);
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (error) {
      // 上游 `File.delete()` 失败不抛：缓存删不掉只是下次重新翻译。
    }
    await this.clearChunkCacheForChapter(book, bookChapter, targetLanguage);
  }

  /** 上游 `deleteTranslationForBook`：删本书该语言的全部整章译文。 */
  async deleteTranslationForBook(book: Book, targetLanguage: string): Promise<void> {
    const folder: string = this.bookFolder(book);
    try {
      if (fileIo.accessSync(folder)) {
        const names: string[] = fileIo.listFileSync(folder);
        const suffix: string = `.${targetLanguage}.nb`;
        for (const name of names) {
          if (name.endsWith(suffix)) {
            try {
              fileIo.unlinkSync(`${folder}/${name}`);
            } catch (error) {
              // 单个文件删不掉不影响其余。
            }
          }
        }
      }
    } catch (error) {
      // 目录读不了等同「没有缓存可删」。
    }
    await this.clearChunkCacheForBook(book, targetLanguage);
  }

  /** 上游 `deleteAllTranslation`：上游只清分块缓存（整章译文不在这里删）。 */
  async deleteAllTranslation(): Promise<void> {
    await this.clearAllChunkCache();
  }

  /**
   * 上游 `getTranslationCacheSize`：遍历每本书目录，累加 `*.nb`（且文件名含 `.`）的体积。
   * 同步返回，单位字节。
   */
  getTranslationCacheSize(): number {
    const root: string = appContext().filesDir;
    const cacheRoot: string = `${root}/book_cache`;
    let total: number = 0;
    try {
      if (!fileIo.accessSync(cacheRoot)) {
        return 0;
      }
      const bookFolders: string[] = fileIo.listFileSync(cacheRoot);
      for (const bookFolder of bookFolders) {
        const folderPath: string = `${cacheRoot}/${bookFolder}`;
        try {
          if (!fileIo.statSync(folderPath).isDirectory()) {
            continue;
          }
          const names: string[] = fileIo.listFileSync(folderPath);
          for (const name of names) {
            if (!name.endsWith('.nb') || name.indexOf('.') < 0) {
              continue;
            }
            try {
              total += fileIo.statSync(`${folderPath}/${name}`).size;
            } catch (error) {
              // 文件在列举与统计之间被删：跳过。
            }
          }
        } catch (error) {
          // 单本目录读不了：跳过。
        }
      }
    } catch (error) {
      return total;
    }
    return total;
  }

  /** 上游 `computeContentHash` = `MD5Utils.md5Encode(content)`。 */
  computeContentHash(content: string): string {
    return md5Hex32(content);
  }

  /** 上游 `computeCacheKey`：`"${bookUrl}_${chapterIndex}_${chunkIndex}_$targetLanguage"`。 */
  computeCacheKey(bookUrl: string, chapterIndex: number, chunkIndex: number, targetLanguage: string): string {
    return `${bookUrl}_${chapterIndex}_${chunkIndex}_${targetLanguage}`;
  }

  /** 上游 `private readAllChunks`：按 chunkIndex 索引，坏行跳过。 */
  private readAllChunks(book: Book, bookChapter: BookChapter, targetLanguage: string): Map<number, TranslationCache> {
    const result: Map<number, TranslationCache> = new Map<number, TranslationCache>();
    const path: string = this.getChunkFile(book, bookChapter, targetLanguage);
    const text: string | undefined = readTextFile(path);
    if (text === undefined || text.length === 0) {
      return result;
    }
    const lines: string[] = text.split('\n');
    for (const rawLine of lines) {
      const line: string = rawLine.trim();
      if (line.length === 0) {
        continue;
      }
      try {
        const chunk: TranslationCache = JSON.parse(line) as TranslationCache;
        result.set(chunk.chunkIndex, chunk);
      } catch (error) {
        // 上游 `catch (_: Exception) { // skip malformed line }`
      }
    }
    return result;
  }

  /** 上游 `getCachedChunks`：只取「原文本哈希一致且成功」的分块，按 chunkIndex 升序。 */
  async getCachedChunks(book: Book, bookChapter: BookChapter, targetLanguage: string,
    contentHash: string): Promise<TranslationCache[]> {
    const all: Map<number, TranslationCache> = this.readAllChunks(book, bookChapter, targetLanguage);
    const matched: TranslationCache[] = [];
    all.forEach((chunk: TranslationCache): void => {
      if (chunk.originalContentHash === contentHash && isSuccessStatus(chunk.status)) {
        matched.push(chunk);
      }
    });
    matched.sort((left: TranslationCache, right: TranslationCache): number => left.chunkIndex - right.chunkIndex);
    return matched;
  }

  /** 上游 `getCachedChunk`。 */
  async getCachedChunk(book: Book, bookChapter: BookChapter, targetLanguage: string,
    chunkIndex: number): Promise<TranslationCache | undefined> {
    const all: Map<number, TranslationCache> = this.readAllChunks(book, bookChapter, targetLanguage);
    return all.get(chunkIndex);
  }

  /** 上游 `saveChunk`：追加一行 JSON。 */
  async saveChunk(book: Book, bookChapter: BookChapter, targetLanguage: string, chunkIndex: number,
    originalChunkContent: string, originalContentHash: string, provider: string, status: number,
    translatedContent: string | undefined, errorMessage: string | undefined): Promise<void> {
    const chunk: TranslationCache = {
      chunkIndex: chunkIndex,
      originalChunkContent: originalChunkContent,
      translatedChunkContent: translatedContent,
      status: status,
      errorMessage: errorMessage,
      originalContentHash: originalContentHash,
      provider: provider
    };
    const path: string = this.getChunkFile(book, bookChapter, targetLanguage);
    ensureDir(this.bookFolder(book));
    appendTextFile(path, `${JSON.stringify(chunk)}\n`);
  }

  /** 上游 `clearChunkCacheForChapter`。 */
  async clearChunkCacheForChapter(book: Book, bookChapter: BookChapter, targetLanguage: string): Promise<void> {
    const path: string = this.getChunkFile(book, bookChapter, targetLanguage);
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (error) {
      // 上游 `chunkFile.delete()` 失败不抛。
    }
  }

  /** 上游 `clearChunkCacheForBook`。 */
  async clearChunkCacheForBook(book: Book, targetLanguage: string): Promise<void> {
    const folder: string = this.bookFolder(book);
    try {
      if (!fileIo.accessSync(folder)) {
        return;
      }
      const names: string[] = fileIo.listFileSync(folder);
      const suffix: string = `.${targetLanguage}.chunks.jsonl`;
      for (const name of names) {
        if (name.endsWith(suffix)) {
          try {
            fileIo.unlinkSync(`${folder}/${name}`);
          } catch (error) {
            // 单文件删不掉不影响其余。
          }
        }
      }
    } catch (error) {
      // 目录读不了等同「没有缓存可删」。
    }
  }

  /** 上游 `clearAllChunkCache`：遍历每本书目录，删所有 `*.chunks.jsonl`。 */
  async clearAllChunkCache(): Promise<void> {
    const cacheRoot: string = `${appContext().filesDir}/book_cache`;
    try {
      if (!fileIo.accessSync(cacheRoot)) {
        return;
      }
      const bookFolders: string[] = fileIo.listFileSync(cacheRoot);
      for (const bookFolder of bookFolders) {
        const folderPath: string = `${cacheRoot}/${bookFolder}`;
        try {
          if (!fileIo.statSync(folderPath).isDirectory()) {
            continue;
          }
          const names: string[] = fileIo.listFileSync(folderPath);
          for (const name of names) {
            if (name.endsWith('.chunks.jsonl')) {
              try {
                fileIo.unlinkSync(`${folderPath}/${name}`);
              } catch (error) {
                // 单文件删不掉不影响其余。
              }
            }
          }
        } catch (error) {
          // 单本目录读不了：跳过。
        }
      }
    } catch (error) {
      // 根目录读不了：无事可做。
    }
  }
}

/** 上游 `TranslationCache.isSuccess`：`status == 1`（`TranslationConstants.STATUS_SUCCESS`）。 */
function isSuccessStatus(status: number | undefined): boolean {
  return status === TRANSLATION_STATUS_SUCCESS;
}

/** 上游 `TranslationConstants.STATUS_SUCCESS`。 */
const TRANSLATION_STATUS_SUCCESS: number = 1;
