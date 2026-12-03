/**
 * `DictionaryGateway` 的实现，对齐上游
 * `app/src/main/java/io/legado/app/data/repository/DictionaryRepositoryImpl.kt`（88 行）。
 *
 * 上游把整本词典存成一个 JSON 文件：
 * `BookHelp.cachePath/<book.getFolderName()>/translation_dictionary.json`。
 * 本地缓存目录口径见 `bookSource/OnlineBookService.ets` 的 `cacheDirOf(context, book)`
 * （`<filesDir>/book_cache/<书名9字+bookUrl md5>/`，与上游 `getFolderNameNoCache` 同形）。
 *
 * 三个方法都是同步的（上游接口就是非 suspend），所以这里也用同步文件 IO。
 * 上游的 `synchronized(getBookLock(book))` 在本地不需要：接口没有异步方法，
 * 调用方无法在两次调用之间交错执行，单线程语义天然排他。
 *
 * `mergeDiscoveredPairs` 的两处细节照上游：
 * - 合并结果与现有相等就直接返回、**不写盘**（避免无谓的磁盘写与 updatedAt 抖动）；
 * - 写盘先写临时文件再 `rename` 覆盖，做不到原子移动就退普通 rename，finally 删临时文件。
 */
import { fileIo } from '@kit.CoreFileKit';
import { BookDictionary, DictPair } from '../../domain/model/TranslationModels';
import { DictionaryGateway } from '../../domain/gateway/DictionaryGateway';
import { mergeDiscoveredPairs } from '../../domain/model/TranslationDictionaryPolicy';
import { Book } from '../../model/Book';
import { OnlineBookService } from '../../bookSource/OnlineBookService';
import { appContext } from '../AppContext';

/** 上游 `DICT_FILE_NAME = "translation_dictionary.json"`。 */
const DICT_FILE_NAME: string = 'translation_dictionary.json';

/** 上游 `Book.bookUrl`；本地的 `Book` 没有这一列，按 `BookRepository.bookUrlOf` 同一口径取。 */
function bookUrlOf(book: Book): string {
  return book.contentPath !== undefined ? book.contentPath
    : (book.androidOriginalPath !== undefined ? book.androidOriginalPath : '');
}

/** 词典文件的绝对路径，对齐上游 `getDictFile(book).absolutePath`。 */
function dictFilePath(book: Book): string {
  const cacheDir: string = OnlineBookService.cacheDirOf(appContext(), book);
  return `${cacheDir}/${DICT_FILE_NAME}`;
}

/** 上游 `readDictionary(book)`：文件不存在或解析失败都回一份空词典。 */
function readDictionary(book: Book): BookDictionary {
  const path: string = dictFilePath(book);
  let exists: boolean = false;
  try {
    exists = fileIo.accessSync(path);
  } catch (_) {
    exists = false;
  }
  if (!exists) {
    return { bookUrl: bookUrlOf(book), pairs: [], updatedAt: Date.now() };
  }
  try {
    const text: string = fileIo.readTextSync(path);
    const parsed: BookDictionary | null = JSON.parse(text) as BookDictionary | null;
    if (parsed === null) {
      return { bookUrl: bookUrlOf(book), pairs: [], updatedAt: Date.now() };
    }
    return {
      bookUrl: parsed.bookUrl !== undefined ? parsed.bookUrl : bookUrlOf(book),
      pairs: parsed.pairs !== undefined ? parsed.pairs : [],
      updatedAt: parsed.updatedAt !== undefined ? parsed.updatedAt : Date.now()
    };
  } catch (_) {
    return { bookUrl: bookUrlOf(book), pairs: [], updatedAt: Date.now() };
  }
}

/** 上游 `saveDictionary(book, dictionary)`：临时文件 + rename，finally 删临时文件。 */
function saveDictionary(book: Book, dictionary: BookDictionary): void {
  const path: string = dictFilePath(book);
  const folder: string = path.substring(0, path.lastIndexOf('/'));
  try {
    if (!fileIo.accessSync(folder)) {
      fileIo.mkdirSync(folder, true);
    }
  } catch (_) {
  }
  const tempPath: string = `${path}.${Date.now()}.tmp`;
  try {
    const file = fileIo.openSync(tempPath,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, JSON.stringify(dictionary));
    } finally {
      fileIo.closeSync(file);
    }
    fileIo.renameSync(tempPath, path);
  } finally {
    try {
      if (fileIo.accessSync(tempPath)) {
        fileIo.unlinkSync(tempPath);
      }
    } catch (_) {
    }
  }
}

export class DictionaryGatewayImpl implements DictionaryGateway {
  /** 上游 `synchronized(getBookLock(book)) { readDictionary(book) }`。 */
  getBookDictionaries(book: Book): BookDictionary {
    return readDictionary(book);
  }

  /**
   * 上游 `mergeDiscoveredPairs(book, newPairs)`。
   *
   * 合并结果与现有相等 → 直接返回现有、不写盘；否则写盘并返回新词典。
   * 上游这里是同步方法（接口非 suspend），本地同样同步。
   */
  mergeDiscoveredPairs(book: Book, newPairs: DictPair[]): BookDictionary {
    const existing: BookDictionary = readDictionary(book);
    const existingPairs: DictPair[] = existing.pairs !== undefined ? existing.pairs : [];
    const mergedPairs: DictPair[] = mergeDiscoveredPairs(existingPairs, newPairs);
    if (samePairs(mergedPairs, existingPairs)) {
      return existing;
    }
    const updated: BookDictionary = {
      bookUrl: existing.bookUrl,
      pairs: mergedPairs,
      updatedAt: Date.now()
    };
    saveDictionary(book, updated);
    return updated;
  }

  /** 上游 `clearBookDictionary(book)`：文件存在才删。 */
  clearBookDictionary(book: Book): void {
    const path: string = dictFilePath(book);
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (_) {
    }
  }
}

/** 上游 `mergedPairs == existingPairs`（data class 逐字段相等）。 */
function samePairs(left: DictPair[], right: DictPair[]): boolean {
  if (left.length !== right.length) {
    return false;
  }
  for (let index = 0; index < left.length; index++) {
    const a: DictPair | undefined = left[index];
    const b: DictPair | undefined = right[index];
    if (a === undefined || b === undefined) {
      return false;
    }
    if (a.original !== b.original || a.translation !== b.translation) {
      return false;
    }
  }
  return true;
}
